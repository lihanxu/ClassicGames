"""iOS host operations for the KungFuScholar test runner."""
import hashlib
import json
import os
import platform
import plistlib
import re
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

from compat48 import simulator_library


def xcrun(*args, timeout=90):
    return subprocess.check_output(["xcrun", *args], text=True, timeout=timeout).strip()


def check_landscape(info):
    key = "UISupportedInterfaceOrientations"
    expected = {"UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"}
    for variant in (key, key + "~ipad", key + "~iphone"):
        if set(info.get(variant, info.get(key, []))) != expected:
            raise RuntimeError("横屏方向声明不符合预期 " + variant)


def targets(mode):
    found = {}
    if mode == "simulator":
        data = json.loads(xcrun("simctl", "list", "devices", "available", "--json"))
        for os_id, devices in data["devices"].items():
            if ".iOS-" not in os_id:
                continue
            for d in devices:
                if any(model in d.get("deviceTypeIdentifier", "") for model in ("iPhone", "iPad")):
                    found[d["udid"]] = (d["name"] + " " + os_id.split(".")[-1], d["state"])
    else:
        with tempfile.TemporaryDirectory() as dest:
            path = Path(dest) / "devices.json"
            xcrun("devicectl", "list", "devices", "--json-output", path, "--timeout", "20")
            devices = json.loads(path.read_text())["result"]["devices"]
        for d in devices:
            hw = d.get("hardwareProperties", {})
            if hw.get("reality") == "physical" and hw.get("productType", "").startswith("iPhone"):
                found[hw["udid"]] = (d["deviceProperties"]["name"] + " " + hw["marketingName"],
                                     d["connectionProperties"].get("tunnelState", "unknown"))
    return found


UNUSED_DESCRIPTIONS = ("NSCameraUsageDescription", "NSPhotoLibraryUsageDescription",
                       "NSMicrophoneUsageDescription")


def strip_empty_descriptions(path):
    # Godot emits these placeholders even without camera, library or microphone features.
    info = plistlib.loads(path.read_bytes())
    empty = [k for k in UNUSED_DESCRIPTIONS if info.get(k) == ""]
    if empty:
        for key in empty:
            del info[key]
        path.write_bytes(plistlib.dumps(info, sort_keys=False))


def check_package(app, play):
    packages = list(app.glob("*.pck"))
    if len(packages) != 1:
        raise RuntimeError("未找到唯一的游戏资源包")
    contents = packages[0].read_bytes()
    automation = b"kfs_auto.gd" in contents
    if automation == play:
        raise RuntimeError("资源包自动操作脚本与所选模式不一致")
    for resource in (b"assets/fonts/OFL.txt", b"MaShanZheng-Regular.ttf", b"hill_path.wav",
                     b"breeze.wav", b"trial_progress.gd"):
        if resource not in contents:
            raise RuntimeError("资源包缺少 " + resource.decode())
    if not (app / "PrivacyInfo.xcprivacy").is_file():
        raise RuntimeError("缺少隐私清单")
    info = plistlib.loads((app / "Info.plist").read_bytes())
    if any(info.get(key) == "" for key in UNUSED_DESCRIPTIONS):
        raise RuntimeError("仍有空白的权限说明")


def build(a, temp, out, hidden, command, notes):
    sim = a.mode == "simulator"
    export = temp / "Export"
    export.mkdir()
    game = temp / "Game"
    preset = game / "export_presets.cfg"
    config = preset.read_text()
    if len(re.findall(r"^\[preset\.\d+\]$", config, re.M)) != 1 or 'platform="iOS"' not in config:
        raise RuntimeError("需要唯一的 iOS 导出预设，请核对 export_presets.cfg")
    bundle = re.search(r'^application/bundle_identifier="([^"]+)"$', config, re.M)
    if not bundle or bundle[1] != "com.kungfuscholar.game":
        raise RuntimeError("应用标识有变化，请先重新确认安装范围")
    bundle = bundle[1] + (".simtest" if sim else "")
    settings = {"export_project_only": "true", "bundle_identifier": f'"{bundle}"'}
    team = os.getenv("KFS_TEAM_ID", "")
    if sim:
        settings["app_store_team_id"] = '"XXXXXXXXXX"'
    elif team:
        if not re.fullmatch("[A-Z0-9]{10}", team):
            raise RuntimeError("检查本机 KFS_TEAM_ID")
        settings["app_store_team_id"] = f'"{team}"'
    elif 'application/app_store_team_id=""' in config:
        raise RuntimeError("请在本机设置 KFS_TEAM_ID 后再构建真机包")
    for setting, value in {"short_version": '"1.0.5"', "version": '"105"'}.items():
        if f'application/{setting}=""' in config:
            settings[setting] = value
    for setting, value in settings.items():
        key = "application/" + setting
        config, n = re.subn("^" + key + "=.*$", key + "=" + value, config, flags=re.M)
        if n != 1:
            raise RuntimeError("导出设置缺失 " + key)
    preset.write_text(config)
    name = "KungFuScholar" if sim else "功夫学家"
    release = a.archive or (a.soak_seconds and not sim)
    export_mode = "--export-release" if release else "--export-debug"
    command(hidden + ["--log-file", temp / "export.log", export_mode, "iOS",
                      export / (name + ".ipa")], out / "export.log", 240)
    strip_empty_descriptions(export / name / (name + "-Info.plist"))
    sdk = "iphonesimulator" if sim else "iphoneos"
    destination = "generic/platform=iOS Simulator" if sim else "generic/platform=iOS"
    if sim and platform.machine() == "arm64" and simulator_library(export, name, a.compat_48):
        notes.append("使用临时 Godot 4.8 ARM64 模拟器兼容库，原始模板未改动。")
    if not sim and a.target:
        if a.target not in targets("device"):
            raise RuntimeError("未识别指定真机")
        destination = "platform=iOS,id=" + a.target
    derived = temp / "Build"
    archive = out / "KungFuScholar.xcarchive"
    configuration = "Release" if release else "Debug"
    # Archive locally with the existing development team. Distribution signing
    # belongs to a separate export, never performed by this runner.
    action = ["-archivePath", archive, "archive"] if a.archive else ["build"]
    if release:
        action.insert(0, "CODE_SIGN_IDENTITY=Apple Development")
    command(["xcodebuild", "-quiet", "-project", export / (name + ".xcodeproj"), "-scheme", name,
             "-configuration", configuration, "-sdk", sdk, "-destination", destination,
             "-derivedDataPath", derived, "ARCHS=" + (platform.machine() if sim else "arm64"),
             *action], out / "xcode.log", 600)
    products = archive / "Products/Applications" if a.archive else derived / "Build/Products" / (configuration + "-" + sdk)
    app = products / (name + ".app")
    info = plistlib.loads((app / "Info.plist").read_bytes())
    if info["CFBundleIdentifier"] != bundle or info["DTPlatformName"] != sdk:
        raise RuntimeError("构建包与目标设备不匹配")
    check_landscape(info)
    check_package(app, a.play)
    notes.append("已检查字体与授权、音轨、存档脚本、隐私清单和自动操作模式。")
    if not sim:
        command(["codesign", "--verify", "--deep", "--strict", app], out / "codesign.log")
    if a.archive:
        manifest = plistlib.loads((app / "PrivacyInfo.xcprivacy").read_bytes())
        if manifest.get("NSPrivacyTracking") or manifest.get("NSPrivacyTrackingDomains"):
            raise RuntimeError("隐私清单出现跟踪声明，请核对实际行为")
        if manifest.get("NSPrivacyCollectedDataTypes"):
            raise RuntimeError("检测到收集数据声明，请与隐私说明核对")
        if any(key in info for key in UNUSED_DESCRIPTIONS):
            raise RuntimeError("发布包包含未预期的权限说明")
        pck = next(app.glob("*.pck"))
        summary = {"bundle": bundle, "configuration": configuration,
                   "version": info["CFBundleShortVersionString"], "build": info["CFBundleVersion"],
                   "minimum_ios": info.get("MinimumOSVersion"), "sdk": info.get("DTSDKName"),
                   "device_family": info.get("UIDeviceFamily"), "orientations": info.get("UISupportedInterfaceOrientations"),
                   "privacy": manifest, "pck_sha256": hashlib.sha256(pck.read_bytes()).hexdigest(),
                   "pck_bytes": pck.stat().st_size, "automated": False, "codesign_verified": True, "signing_mode": "development"}
        (out / "release.json").write_text(json.dumps(summary, indent=2, ensure_ascii=False))
        notes.append("已生成本机 Release 归档及 [构建摘要](release.json)。未上传、未安装，不代表分发审核通过。")
    notes.append(f"已构建 {bundle} ({sdk})")
    return app, bundle


def finished(path):
    return path.is_file() and any(x.startswith("DONE failures=") for x in path.read_text().splitlines())


def collect_device(target, bundle, run, results, seconds):
    source = "Documents/" + run
    def fetch(remote, local):
        xcrun("devicectl", "device", "copy", "from", "--device", target, "--domain-type",
              "appDataContainer", "--domain-identifier", bundle, "--source", remote,
              "--destination", local, "--timeout", "45")
    with tempfile.TemporaryDirectory() as tmp:
        deadline = time.monotonic() + seconds + 150
        for attempt in range(60 + seconds // 12):
            time.sleep(6 if attempt == 0 else (12 if seconds else 2))
            log = Path(tmp) / str(attempt)
            if time.monotonic() > deadline:
                break
            try:
                fetch(source + "/report.txt", log)
            except subprocess.CalledProcessError:
                if attempt >= 3:
                    raise
                continue
            if finished(log):
                break
    fetch(source, results)


def deploy(a, app, bundle, run, results, notes):
    target = a.target
    item = targets(a.mode).get(target)
    if not item:
        raise RuntimeError("目标设备不可用，请重新运行 targets")
    name, state = item
    notes.append("设备 " + name)
    if a.mode == "device":
        if not a.confirmed or state != "connected":
            raise RuntimeError("真机未连接或缺少本次授权")
        xcrun("devicectl", "device", "install", "app", "--device", target, app, "--timeout", "90", timeout=100)
        xcrun("devicectl", "device", "process", "launch", "--device", target, bundle, "--timeout", "25")
        if not a.play:
            collect_device(target, bundle, run, results, a.soak_seconds or 0)
        return

    boot = state == "Shutdown"
    if not a.confirmed and (not boot or subprocess.run(["pgrep", "-x", "Simulator"],
                                                      stdout=subprocess.DEVNULL).returncode != 1):
        raise RuntimeError("模拟器可能正在使用，先确认或选关闭的独立设备。未启动或安装。")
    if state not in ("Shutdown", "Booted"):
        raise RuntimeError("模拟器状态未稳定")
    if boot:
        xcrun("simctl", "boot", target)
    launched = False
    try:
        xcrun("simctl", "bootstatus", target, timeout=150)
        xcrun("simctl", "install", target, app, timeout=240)
        if a.play:
            subprocess.run(["open", "-a", "Simulator", "--args", "-CurrentDeviceUDID", target], check=True)
        xcrun("simctl", "launch", target, bundle)
        launched = True
        if a.play:
            return
        container = Path(xcrun("simctl", "get_app_container", target, bundle, "data"))
        folder = container / "Documents" / run
        deadline = time.monotonic() + 450 + (a.soak_seconds or 0)
        while time.monotonic() < deadline and not finished(folder / "report.txt"):
            time.sleep(1)
        shutil.copytree(folder, results)
    finally:
        if not (launched and a.play):
            try:
                if launched:
                    subprocess.run(["xcrun", "simctl", "terminate", target, bundle], timeout=25)
            finally:
                if boot:
                    xcrun("simctl", "shutdown", target)
