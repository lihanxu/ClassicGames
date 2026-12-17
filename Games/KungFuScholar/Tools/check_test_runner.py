"""Exercise the skill's launch guards and report checks without booting a device."""
from pathlib import Path
import plistlib
import sys
import tempfile
import unittest
from unittest.mock import patch
from contextlib import redirect_stderr
from io import StringIO

sys.dont_write_bytecode = True
for parent in Path(__file__).resolve().parents:
    scripts = parent / ".agents/skills/godot-ios-test/scripts"
    if scripts.is_dir():
        sys.path.insert(0, str(scripts))
        break
import apple
import run


class RunnerTests(unittest.TestCase):
    def parse(self, *args):
        with patch.object(sys, "argv", ["run.py", *args]):
            return run.arguments()

    def test_visibility(self):
        self.assertEqual(self.parse().mode, "headless")
        with redirect_stderr(StringIO()):
            for args in [("window",), ("device", "--target", "fake"),
                         ("simulator", "--target", "fake", "--play"),
                         ("device", "--confirmed"), ("simulator", "--save-app")]:
                with self.assertRaises(SystemExit):
                    self.parse(*args)
        self.assertTrue(self.parse("device", "--build-only").build_only)

    def test_archive_is_local_only(self):
        ok = self.parse("device", "--build-only", "--play", "--archive")
        self.assertTrue(ok.archive and ok.build_only and ok.play)
        with redirect_stderr(StringIO()):
            for args in (("device", "--play", "--target", "fake", "--confirmed"),
                         ("device", "--build-only"), ("headless",),
                         ("simulator", "--build-only", "--play")):
                with self.assertRaises(SystemExit):
                    self.parse(*args, "--archive")

    def test_busy_simulator(self):
        args = self.parse("simulator", "--target", "fake")
        with patch.object(apple, "targets", return_value={"fake": ("test","Booted")}), \
                patch.object(apple, "xcrun") as command:
            with self.assertRaises(RuntimeError):
                apple.deploy(args, None, "app", "case", None, [])
            command.assert_not_called()

    def test_package_modes(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            info = root / "Info.plist"
            info.write_bytes(plistlib.dumps({"NSCameraUsageDescription": "",
                                            "NSMicrophoneUsageDescription": "保留已有用途"}))
            apple.strip_empty_descriptions(info)
            self.assertEqual(plistlib.loads(info.read_bytes()), {"NSMicrophoneUsageDescription": "保留已有用途"})
            (root / "PrivacyInfo.xcprivacy").write_bytes(plistlib.dumps({}))
            package = root / "demo.pck"
            base = b"assets/fonts/OFL.txt MaShanZheng-Regular.ttf hill_path.wav breeze.wav trial_progress.gdc"
            package.write_bytes(base)
            apple.check_package(root, True)
            with self.assertRaises(RuntimeError):
                apple.check_package(root, False)
            package.write_bytes(base + b" kfs_auto.gdc")
            apple.check_package(root, False)
            with self.assertRaises(RuntimeError):
                apple.check_package(root, True)
            package.write_bytes(base.replace(b"OFL.txt", b""))
            with self.assertRaises(RuntimeError):
                apple.check_package(root, True)

    def test_report(self):
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / "report.txt"
            lines = ["RUN sample skill","PASS Court ready"]
            lines += ["PASS " + marker for marker in run.REQUIRED["skill"]]
            lines += [name + " position=(0,0)" for name in run.SHOTS["skill"]]
            lines += ["PASS Court ready","court position=(0,0)","DONE failures=0"]
            complete = "\n".join(lines)
            log.write_text(complete)
            self.assertGreater(run.validate(log.parent, "sample", "skill", False), 0)
            for token in ("sample", "PASS Charge spent", "ready position=", "DONE failures=0"):
                log.write_text(complete.replace(token, ""))
                with self.assertRaises(RuntimeError):
                    run.validate(log.parent, "sample", "skill", False)


if __name__ == "__main__":
    unittest.main()
