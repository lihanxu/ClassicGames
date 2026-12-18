"""Local Godot 4.8 debug iOS template only. Work exclusively inside a disposable export."""
import hashlib
import struct
import subprocess


def fingerprint(path):
    with path.open("rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def simulator_library(export, name, opt_in):
    lib = export / (name + ".xcframework")
    sim = lib / "ios-arm64_x86_64-simulator/libgodot.a"
    if not sim.exists():
        return False  # Let Xcode handle templates using a different layout.
    archs = subprocess.check_output(["xcrun", "lipo", "-archs", sim], text=True).split()
    if "arm64" in archs:
        return False
    if not opt_in:
        raise RuntimeError("模拟器库缺少 arm64。优先使用匹配模板。本项目已知的 4.8 模板可选择 --compat-48。")
    device = lib / "ios-arm64/libgodot.a"
    if (fingerprint(sim) != "36aee529152144b23a8297c06c9ede701e7926a02ec0c18c2c79f438045976f1"
            or fingerprint(device) != "8ee7ff9534ec5c37e4ae060569abf7542693c930c6859800abbacdad4d1d55d8"):
        raise RuntimeError("模板与已验证的 4.8 调试库不一致，停止兼容构建。")
    data = bytearray(device.read_bytes())
    pos, count = 8, 0
    while pos < len(data):
        member = data[pos:pos+16].strip()
        length = int(data[pos+48:pos+58])
        start = pos + 60 + (int(member[3:]) if member.startswith(b"#1/") else 0)
        pos += 60 + length + length % 2
        if struct.unpack_from("<I", data, start)[0] != 0xfeedfacf:
            continue
        offset = start + 32
        for _ in range(struct.unpack_from("<I", data, start+16)[0]):
            command, size = struct.unpack_from("<II", data, offset)
            if command == 0x32:  # LC_BUILD_VERSION, iOS -> simulator
                if struct.unpack_from("<I", data, offset+8)[0] != 2:
                    raise RuntimeError("Unexpected platform")
                struct.pack_into("<I", data, offset+8, 7)
                count += 1
            offset += size
    if count != 2406:
        raise RuntimeError("Unexpected archive layout")
    arm = export / "sim-arm64.a"
    arm.write_bytes(data)
    fat = export / "sim-fat.a"
    subprocess.run(["xcrun", "lipo", "-create", sim, arm, "-output", fat], check=True)
    fat.replace(sim)
    # This OpenGL compatibility build only references the two missing Metal domain strings.
    with (export / name / "dummy.cpp").open("a") as f:
        f.write("""
#include <TargetConditionals.h>
#if TARGET_OS_SIMULATOR && defined(__arm64__)
extern "C" {
extern const void *const MTLIOErrorDomain = __builtin___CFStringMakeConstantString("MTLIOErrorDomain");
extern const void *const MTLTensorDomain = __builtin___CFStringMakeConstantString("MTLTensorDomain");
}
#endif
""")
    return True
