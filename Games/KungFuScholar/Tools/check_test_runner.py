"""Exercise the skill's launch guards and report checks without booting a device."""
from pathlib import Path
import csv
import plistlib
import json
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
import check_first_play as play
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

    def test_landscape_and_simulators(self):
        devices = [{"udid": kind, "name": kind, "deviceTypeIdentifier": "com.apple." + kind,
                    "state": "Shutdown"} for kind in ("iPhone", "iPad", "Watch")]
        listing = {"devices": {"com.apple.iOS-27-2": devices}}
        with patch.object(apple, "xcrun", return_value=json.dumps(listing)):
            self.assertEqual(set(apple.targets("simulator")), {"iPhone", "iPad"})
        both = ["UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"]
        apple.check_landscape({"UISupportedInterfaceOrientations": both})
        for broken in ({}, {"UISupportedInterfaceOrientations": both[:1]},
                       {"UISupportedInterfaceOrientations": both, "UISupportedInterfaceOrientations~ipad": both[1:]}):
            with self.assertRaises(RuntimeError):
                apple.check_landscape(broken)

    def test_busy_simulator(self):
        args = self.parse("simulator", "--target", "fake")
        with patch.object(apple, "targets", return_value={"fake": ("test","Booted")}), \
                patch.object(apple, "xcrun") as command:
            with self.assertRaises(RuntimeError):
                apple.deploy(args, None, "app", "case", None, [])
            command.assert_not_called()

    def test_endurance_scope(self):
        args = ("--suite", "trial", "--soak-seconds", "1800")
        self.assertEqual(self.parse("device", "--build-only", *args).soak_seconds, 1800)
        with redirect_stderr(StringIO()):
            for case in (("device", "--target", "fake", *args),
                         ("window", "--confirmed", *args), ("headless", "--soak-seconds", "60"),
                         ("headless", "--suite", "trial", "--soak-seconds", "1801"),
                         ("device", "--build-only", "--play", *args)):
                with self.assertRaises(SystemExit):
                    self.parse(*case)

    def test_endurance_metrics(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder)
            log = path / "report.txt"
            markers = run.REQUIRED["trial"]
            trial = ["PASS " + x for x in markers[:markers.index("Fresh replay") + 1]]
            samples = [f"SAMPLE {sec*1000} 1000 60 18 gate" for sec in range(1, 61)]
            lines = samples + trial + ["LAP 1 60020"]
            log.write_text("\n".join(lines))
            self.assertIn("60.0 帧", run.endurance_metrics(path, 60, True))
            for invalid in (lines[1:], lines[:-1], lines[:-1] + ["LAP 1 59990"],
                            lines + ["LAP 2 60040"]):
                log.write_text("\n".join(invalid))
                with self.assertRaises(RuntimeError):
                    run.endurance_metrics(path, 60, True)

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

    def test_collectible_routes(self):
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / "report.txt"
            for suite in ("trial", "all"):
                cases = tuple(run.SHOTS) if suite == "all" else ("trial",)
                lines = ["RUN sample " + suite]
                for case in cases:
                    lines += ["PASS " + marker for marker in run.REQUIRED[case]]
                    lines += [name + " position=(0,0)" for name in run.SHOTS[case]]
                if suite == "all":
                    lines += ["PASS Lookout page on return", "PASS West page before lamps",
                              "PASS Book 竹影画笺", "PASS Book 西檐画笺",
                              "return_page position=(0,0)", "west position=(0,0)"]
                lines += ["PASS Court ready"] * len(cases)
                lines += ["PASS Victory pages " + ("3" if suite == "all" else "1"),
                          "court position=(0,0)", "DONE failures=0"]
                complete = "\n".join(lines)
                log.write_text(complete)
                self.assertGreater(run.validate(log.parent, "sample", suite, False), 0)
                for token in ("PASS Victory pages", "PASS Book 西檐画笺", "west position="):
                    if token in complete:
                        log.write_text(complete.replace(token, ""))
                        with self.assertRaises(RuntimeError):
                            run.validate(log.parent, "sample", suite, False)

    def test_ridge_and_guardian_routes(self):
        routes = {
            "river": (["Slide fly", "Open satchel", "Preview album", "Skip verse path", "Lower cave bypass",
                       "Jump above tide pearl", "Cross stone bridge", "First bell terrace", "Twin bell shield", "Evade lion rush"],
                      ["bells","bridge"]),
            "river_wave": (["Tap fly", "Complete missing line", "Ride paper cranes", "Land by bell", "Freeze ink tide",
                            "Reed scroll", "Cave scroll", "Upper cave lantern", "Poem complete",
                            "Three echoes", "Crystal chain", "Stop lion rush", "Three kites without landing"] +
                           [f"Return from poem {i}" for i in range(3)],
                           ["reed", "moon", "cloud_scroll", "echo", "sail", "lantern", "high_path",
                            "verse", "cranes", "guard", "parry", "kites", "kite_guard"]),
        }
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / "report.txt"
            for suite, (markers, images) in routes.items():
                lines = ["RUN sample " + suite, "PASS Court ready"]
                lines += ["PASS " + name for name in run.RIVER_MARKERS + markers]
                lines += [name + " position=(0,0)" for name in run.RIVER_SHOTS + images + ["court"]]
                lines.append("DONE failures=0")
                log.write_text("\n".join(lines))
                self.assertGreater(run.validate(log.parent, "sample", suite, False), 0)
                swapped = lines.copy()
                first = swapped.index("PASS Broken shore")
                last = swapped.index("PASS Last sprint")
                swapped[first], swapped[last] = swapped[last], swapped[first]
                log.write_text("\n".join(swapped))
                with self.assertRaisesRegex(RuntimeError, "追舟阶段"):
                    run.validate(log.parent, "sample", suite, False)
                for token in markers + images + ["Fly ready", "Cloud and fly ready", "Landing feedback", "Heavy hit feedback",
                                                 "air_ready", "landing", "impact", "cloud_ready", "Broken shore", "Drum repels tide", "Last sprint",
                                                 "Board boat", "Arrival untimed", "tailwind", "handover", "harbour"]:
                    with self.subTest(suite=suite, missing=token):
                        log.write_text("\n".join(line for line in lines if line != "PASS " + token
                                                 and not line.startswith(token + " position=")))
                        with self.assertRaises(RuntimeError):
                            run.validate(log.parent, "sample", suite, False)

    def test_river_observations(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "observations.csv"
            play.create(path, play.RIVER)
            with self.assertRaises(FileExistsError):
                play.create(path, play.RIVER)
            with patch("builtins.print"):
                self.assertEqual(play.summarize_river(path), 2)
                # Synthetic fixtures only. No sample data is saved to the project.
                rows = [[k, "灯窟", "上层", 0, 1, 2, 1, 3, 2, 1, 0, "结算", 600, 240]
                        for k in play.IDS]

                def result():
                    with path.open("w", newline="", encoding="utf-8-sig") as f:
                        csv.writer(f).writerows([play.RIVER, *rows])
                    return play.summarize_river(path)

                rows[0][11] = "追舟"
                self.assertEqual(result(), 0)
                rows[1][10] = 1
                self.assertEqual(result(), 1)
                rows[1][10] = 0
                for row in rows:
                    row[-1] = ""
                self.assertEqual(result(), 2)
                rows[0][7] = 4
                with self.assertRaises(ValueError):
                    result()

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
