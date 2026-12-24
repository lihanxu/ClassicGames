"""Run from KungFuScholar. Requires Python 3.9+, Godot and (for iOS) Xcode."""
import argparse
import datetime
import os
from pathlib import Path
import re
import secrets
import shutil
import struct
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
from apple import targets, build, deploy

HERE = Path(__file__).resolve().parent
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
ROOT = Path.cwd()
if (ROOT / "Games/KungFuScholar/GodotProject/project.godot").is_file():
    ROOT = ROOT / "Games/KungFuScholar"
CHECKS = ("player", "training", "fullscreen", "skill", "adventure", "river")
SHOTS = {"trial": ["title", "privacy", "licenses", "letter", "trailhead", "farewell", "sound_panel", "lesson", "wheel", "lost", "takeoff", "seals", "continue_game", "review", "lookout", "story", "pavilion", "sun", "map", "crane", "blossom", "badger", "high_palm", "puppet", "sweep", "guardian", "warning", "gate", "victory",
                  "ferry", "spring", "ferry_won"],
         "skill": ["poem", "correct", "ready", "power"],
         "training": ["combo", "jump", "reverse", "edge_left", "edge_right", "buffered"]}
REQUIRED = {"trial": ["Entry", "Privacy access", "Embedded licenses", "Guide closed", "Wet letter", "Visible movement HUD", "Reach root takeoff", "Clear root", "Farewell reward", "Music toggle", "Sound persisted", "Slide to reverse", "Fine approach", "Immediate stop", "Three rapid taps", "Stationary skill target", "Skill contrast restored", "Post cleared", "Failure screen", "Retry", "Takeoff cue 0", "Takeoff cue 1", "Takeoff cue 2", "Continuous trail", "Three seals", "Wave jump cue", "Continue offered", "Resume progress", "Review poem", "Poem on summit", "Story paused", "Optional page",
                       "Sun first", "Mountain map", "Poetry lamps", "Crane warns", "Crane grounded", "Crane defeated",
                       "Roof path", "Tail dodged", "Badger defeated", "Second form", "High warning",
                       "Ducked high wave", "Collected page", "Puppet warning", "Sweep dodged", "Three punch finish", "Shield blocked",
                      "Shield down", "Guardian defeated", "Trial won", "Fresh replay",
                      "Ferry data", "Ferry post", "Ferry seals", "Ferry poem", "Ferry won", "Separate best times"],
            "skill": ["Complete poem", "Charge ready", "Hit 1 to 20", "Charge spent"],
            "training": ["Hit 5 to 0", "Round reset", "Two-finger jump", "Cleared post",
                         "Facing left", "Hit 1 to 40", "Wall left", "Wall right",
                         "Tap before landing", "Buffered jump", "Single buffered jump", "On post", "Off post", "Ledge jump"]}


RIVER_SHOTS = ["cloud_ready","air_ready","landing","impact","tailwind","handover","harbour","fork_bridge","dispatch","lights","album","river_title","bank","flight","fork","drum","cloud","cave","elite","relay","lion","lion_rush","surge","flood","tide","delivered"]
CHASE_SEQUENCE = ["Broken shore","Drum repels tide","Last sprint","Board boat","Arrival untimed"]
RIVER_MARKERS = CHASE_SEQUENCE + ["Cloud and fly ready","Fly ready","Landing feedback","Heavy hit feedback","Kite lamp","Kite reward matches route","Opening dispatch","Landing lights","Album matches route","Return to results","River entry","Clear long gap","Fork reached","Cloud gate","Cloud step","Cave gate","Defeat elite","Wave fist","Double jump gate","Wind relay","Guardian stage","Defeat lion","Second style","Clear ground wave","Flood stage","Delivered letter"]


def arguments():
    p = argparse.ArgumentParser(description="功夫学家回归测试。默认只运行无窗口检查。")
    p.add_argument("mode", nargs="?", default="headless",
                   choices=["headless", "window", "simulator", "device", "targets"])
    p.add_argument("--target", help="从 targets 获取的确切 UDID")
    p.add_argument("--suite", choices=["skill", "training", "trial", "river", "river_wave", "all"], default="all")
    p.add_argument("--size", help="桌面窗口宽x高，例如 1280x720")
    p.add_argument("--confirmed", action="store_true", help="仅在本次显性操作获用户确认后使用")
    p.add_argument("--compat-48", action="store_true", help="允许已知模板的临时 ARM64 模拟器兼容构建")
    p.add_argument("--archive", action="store_true", help="在本机生成 iOS Release 归档，禁止自动操作和安装")
    p.add_argument("--build-only", action="store_true", help="只验证 iOS 编译，不安装，结束后释放副本")
    p.add_argument("--save-app", action="store_true", help="保留无自动操作的模拟器体验包 ZIP")
    p.add_argument("--play", action="store_true", help="直接体验，不注入自动操作，不截图")
    p.add_argument("--soak-seconds", type=int, help="循环首关并测渲染帧间隔，60 到 1800 秒。无窗口仅预演两轮。")
    a = p.parse_args()
    if a.soak_seconds is not None:
        if (a.mode not in ("headless", "simulator", "device") or a.play or a.suite != "trial"
                or not 60 <= a.soak_seconds <= 1800):
            p.error("耐久测试仅支持 --suite trial，60 到 1800 秒，不能与 --play 同用")
    ios = a.mode in ("device", "simulator")
    if a.archive and not (a.mode == "device" and a.build_only and a.play and not a.target):
        p.error("--archive 仅用于 device --build-only --play，不能指定设备")
    if a.save_app and not (a.mode == "simulator" and a.build_only and a.play):
        p.error("--save-app 仅用于 simulator --build-only --play")
    if a.size and (a.mode != "window" or not re.fullmatch(r"[1-9]\d{2,3}x[1-9]\d{2,3}", a.size)):
        p.error("--size 仅用于 window，格式如 1280x720")
    if (a.target or a.build_only) and not ios:
        p.error("--target 和 --build-only 仅用于 iOS")
    if a.compat_48 and a.mode != "simulator":
        p.error("--compat-48 仅用于 simulator")
    if a.play and (a.mode in ("headless", "targets") or a.suite != "all"):
        p.error("--play 仅用于体验，不能指定测试场景")
    if ios and not a.build_only and not a.target:
        p.error("需要用 --target 指定设备，先运行 targets")
    if not a.build_only and (a.mode in ("device", "window") or a.play) and not a.confirmed:
        p.error("此操作会在前台打开游戏，请先向用户确认本次操作范围")
    return a


def command(args, log, timeout=120, **kwargs):
    with log.open("w") as out:
        result = subprocess.run(args, stdout=out, stderr=subprocess.STDOUT,
                                timeout=timeout, **kwargs)
    output = log.read_text(errors="replace")
    if result.returncode or "SCRIPT ERROR:" in output or re.search(r"^ERROR:", output, re.M):
        print(output[-1600:], file=sys.stderr)
        raise RuntimeError("命令失败，详见 " + log.name)
    return output


def validate(folder, run, suite, rendered):
    log = (folder / "report.txt").read_text().splitlines()
    if (not log or log[0] != f"RUN {run} {suite}" or log[-1] != "DONE failures=0"
            or any(x.startswith("FAIL") for x in log) or "PASS Court ready" not in log):
        raise RuntimeError("报告缺失、未完成或含失败项，请查看 " + str(folder))
    pictures = []
    scenes = 0
    for case, shots in SHOTS.items():
        if suite in (case, "all"):
            scenes += int(case != 'trial')
            pictures.extend(shots)
            for marker in REQUIRED[case]:
                if "PASS " + marker not in log:
                    raise RuntimeError("未验证 " + marker)
    if suite == "all":
        pictures.extend(["return_page", "west"])
        for marker in ["Lookout page on return", "West page before lamps", "Book 竹影画笺", "Book 西檐画笺", "Victory pages 3"]:
            if "PASS " + marker not in log:
                raise RuntimeError("未验证 " + marker)
    elif suite == "trial" and "PASS Victory pages 1" not in log:
        raise RuntimeError("未核对画笺结算")
    if suite in ("river","river_wave"):
        if suite == "river_wave":
            pictures.extend(["reed","moon","cloud_scroll","echo","sail","lantern","high_path","verse","cranes","guard","parry","kites","kite_guard"])
            for marker in ["Tap fly","Three kites without landing","Stop lion rush","Complete missing line","Ride paper cranes","Land by bell","Freeze ink tide","Reed scroll","Cave scroll","Upper cave lantern","Poem complete","Three echoes","Crystal chain","Return from poem 0","Return from poem 1","Return from poem 2"]:
                if "PASS " + marker not in log:
                    raise RuntimeError("全收集路线缺少检查 " + marker)
        else:
            pictures.extend(["bells","bridge"])
            for marker in ["Slide fly","Cross stone bridge","First bell terrace","Twin bell shield","Evade lion rush","Open satchel","Preview album","Skip verse path","Lower cave bypass","Jump above tide pearl"]:
                if "PASS " + marker not in log:
                    raise RuntimeError("普通路线缺少检查 " + marker)
        pictures.extend(RIVER_SHOTS)
        for marker in RIVER_MARKERS:
            if "PASS " + marker not in log:
                raise RuntimeError("未验证 " + marker)
        if [line[5:] for line in log if line.startswith("PASS ") and line[5:] in CHASE_SEQUENCE] != CHASE_SEQUENCE:
            raise RuntimeError("追舟阶段顺序不符或重复")
    pictures.append("court")
    if log.count("PASS Court ready") != scenes + 1:
        raise RuntimeError("缺少场景复位记录")
    for name in pictures:
        if not any(line.startswith(name + " position=") for line in log):
            raise RuntimeError("缺少场景记录 " + name)
    if rendered:
        if "PASS Full window" not in log:
            raise RuntimeError("没有全屏检查记录")
        for name in pictures:
            file = folder / (name + ".png")
            with file.open("rb") as f:
                header = f.read(24)
                if len(header) != 24:
                    raise RuntimeError("截图缺少文件头 " + name)
                f.seek(-12, os.SEEK_END)
                end = f.read(12)
            if (not header.startswith(b"\x89PNG\r\n\x1a\n")
                    or end[4:8] != b"IEND" or file.stat().st_size < 512
                    or "PASS Framebuffer " + str(struct.unpack(">II", header[16:])) not in log
                    or "PASS Screenshot " + name not in log):
                raise RuntimeError("截图无效 " + name)
    return sum(x.startswith("PASS ") for x in log)


def endurance_metrics(folder, seconds, rendered):
    lines = (folder / "report.txt").read_text().splitlines()
    laps = [list(map(int, x.split()[1:])) for x in lines if x.startswith("LAP ")]
    if not laps or [row[0] for row in laps] != list(range(1, len(laps) + 1)):
        raise RuntimeError("缺少连续的首关记录")
    # The independent ferry demo runs once after the last primary-route lap.
    required = REQUIRED["trial"]
    start = 0
    for lap, elapsed in laps:
        end = lines.index(f"LAP {lap} {elapsed}", start)
        for marker in required[:required.index("Fresh replay") + 1]:
            if "PASS " + marker not in lines[start:end]:
                raise RuntimeError(f"首关第 {lap} 轮缺少记录 " + marker)
        start = end + 1
    if not rendered:
        if len(laps) != 2:
            raise RuntimeError("未完成两轮预跑")
        return
    samples = [x.split()[1:] for x in lines if x.startswith("SAMPLE ")]
    duration = laps[-1][1]
    last = frames = worst = 0
    location = ""
    for end, interval, count, slow, segment in samples:
        end, interval, count, slow = map(int, (end, interval, count, slow))
        if interval < 1000 or end != last + interval or count < 1 or not 0 < slow <= interval:
            raise RuntimeError("帧间隔采样不连续")
        last = end
        frames += count
        if slow > worst:
            worst, location = slow, f"{end / 1000:.1f}s 附近 {segment}"
    if duration < seconds * 1000 or not last or not 0 <= duration - last < 1000:
        raise RuntimeError("运行时长或采样覆盖不足")
    return (f"完成 {len(laps)} 轮，耗时 {duration / 1000:.1f} 秒，采样区间平均 {frames * 1000 / last:.1f} 帧/秒，"
            f"最长游戏帧间隔 {worst} 毫秒（{location}）。仅含自动静音场景，需另测内存、温升及音频。")


def inject(game, run, suite, seconds=None):
    script = (HERE / "court.gd").read_text().replace("@RUN@", run).replace("@SUITE@", suite)
    script = script.replace("@SECONDS@", str(seconds or 0))
    path = game / "kfs_auto.gd"
    config = game / "project.godot"
    content = config.read_text()
    if path.exists() or "KFSAuto=" in content:
        raise RuntimeError("测试脚本名称冲突")
    path.write_text(script)
    line = 'KFSAuto="*res://kfs_auto.gd"'
    if "[autoload]" in content:
        content = content.replace("[autoload]", "[autoload]\n" + line, 1)
    else:
        content += "\n[autoload]\n" + line + "\n"
    config.write_text(content)


def execute(a, temp, out, run, notes):
    game = temp / "Game"
    shutil.copytree(ROOT / "GodotProject", game, ignore=shutil.ignore_patterns(".godot", ".DS_Store"))
    engine = [GODOT, "--path", game]
    hidden = engine + ["--headless"]
    # On a cold import Godot initializes the default theme before importing the TTF.
    project = game / "project.godot"
    original = project.read_text()
    project.write_text(re.sub(r"^theme/custom_font=.*$", "", original, flags=re.M))
    command(hidden + ["--import", "--log-file", temp / "import.log"], out / "import.log")
    project.write_text(original)
    if not a.play:
        tools = temp / "Tools"
        tools.mkdir()
        for name in CHECKS:
            script = "check_" + name + ".gd"
            shutil.copy2(ROOT / "Tools" / script, tools)
            result = command(hidden + ["--fixed-fps", "60", "--log-file", temp / "test.log",
                                       "--script", "../Tools/" + script, "--quit-after", "8500"],
                             out / (name + ".log"))
            marker = name.capitalize() + " checks: PASS"
            if marker not in result.splitlines():
                raise RuntimeError("缺少成功标记 " + marker)
            notes.append(marker)
            print(marker, flush=True)
        shutil.copy2(ROOT / "Tools/check_restart.gd", tools)
        for phase in ("write", "read"):
            output = command(hidden + ["--fixed-fps", "60", "--log-file", temp / "restart.log",
                                       "--script", "../Tools/check_restart.gd", "--quit-after", "120",
                                       "--", run, phase], out / ("restart_" + phase + ".log"))
            marker = f"Restart {phase}: PASS"
            if marker not in output.splitlines():
                raise RuntimeError("缺少成功标记 " + marker)
            notes.append(marker)
        inject(game, run, a.suite, a.soak_seconds)
        dry = out / "dry"
        command(hidden + ["--fixed-fps", "60", "--quit-after", "19500" if a.soak_seconds else "9600", "--log-file", temp / "dry.log"],
                out / "dry.log", env=dict(os.environ, KFS_OUTPUT=str(dry)))
        total = validate(dry, run, a.suite, False)
        if a.soak_seconds:
            endurance_metrics(dry, a.soak_seconds, False)
            notes.append("无窗口耐久预演通过两轮，未计真实时长。")
        notes.append(f"无窗口场景预跑通过 {total} 项，无渲染截图。")
    if a.mode == "headless":
        return "PASS"
    results = out / "capture"
    if a.mode == "window":
        args = ["--resolution", a.size or "1280x720"]
        if a.play:
            # Start the user's source game, independent of the temporary copy's lifetime.
            with (out / "window.log").open("w") as log:
                subprocess.Popen([GODOT, "--path", ROOT / "GodotProject", *args],
                                 stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
            return "LAUNCH_REQUESTED"
        command(engine + args + ["--log-file", temp / "window.log"], out / "window.log",
                env=dict(os.environ, KFS_OUTPUT=str(results)), timeout=150)
    else:
        app, bundle = build(a, temp, out, hidden, command, notes)
        if a.build_only:
            if a.save_app:
                archive = out / "KungFuScholar-Simulator.zip"
                subprocess.run(["ditto", "-c", "-k", "--keepParent", app, archive], check=True)
                notes.append("[模拟器体验包](KungFuScholar-Simulator.zip) 仅适用于匹配架构的模拟器。")
            return "BUILD_ONLY"
        deploy(a, app, bundle, run, results, notes)
        if a.play:
            return "LAUNCHED"
    total = validate(results, run, a.suite, not a.soak_seconds)
    if a.soak_seconds:
        notes.append(endurance_metrics(results, a.soak_seconds, True))
        return "PASS"
    notes.append(f"游戏内自动验证通过 {total} 项，含截图保存。请另行目检画面。")
    return "PASS"


def main():
    a = arguments()
    if a.mode == "targets":
        for mode in ("simulator", "device"):
            for key, (name, state) in targets(mode).items():
                print(mode, key, name, state)
        return 0
    if not (ROOT / "GodotProject/project.godot").is_file():
        raise RuntimeError("请从 KungFuScholar 项目根目录运行")
    run = "kfs_" + datetime.datetime.now().strftime("%Y%m%d_%H%M%S") + "_" + secrets.token_hex(4)
    out = ROOT / "Documents/TestReports" / (run + "_" + a.mode)
    out.mkdir(parents=True)
    print("报告", out, flush=True)
    notes = [f"任务 {run}", f"模式 {a.mode} / " + ("直接体验" if a.play else a.suite)]
    status = "FAILED"
    try:
        with tempfile.TemporaryDirectory(prefix="kfs-check-") as tmp:
            status = execute(a, Path(tmp), out, run, notes)
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        notes.append(str(error))
        print(error, file=sys.stderr)
        return 1
    finally:
        pictures = sorted((out / "capture").glob("*.png"))
        links = [f"[{f.stem}](capture/{f.name})" for f in pictures]
        if (out / "dry/report.txt").exists():
            links.append("[无窗口预跑](dry/report.txt)")
        if (out / "capture/report.txt").exists():
            links.append("[原始日志](capture/report.txt)")
        (out / "report.md").write_text(f"# {status} · 功夫学家\n\n" + "\n\n".join(notes)
                                      + "\n\n" + " · ".join(links) + "\n")
        print(status, out / "report.md", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
