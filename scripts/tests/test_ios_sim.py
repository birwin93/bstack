from __future__ import annotations

import json
import os
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[2] / "skills/ios-sim/scripts"


def udid(letter: str) -> str:
    return f"{letter * 8}-AAAA-4AAA-AAAA-AAAAAAAAAAAA"


# Keeps the simulators in devices.json and logs every call that changes one.
XCRUN = """#!/usr/bin/env python3
import json, os, sys
root = os.environ["STUB_ROOT"]
path = root + "/devices.json"
if not os.path.exists(path): sys.exit(1)
devices = json.load(open(path))
command, args = sys.argv[2], sys.argv[3:]
if command == "list":
    print(json.dumps({"devices": {"iOS": devices}})); sys.exit()
open(root + "/calls", "a").write(" ".join([command, *args]) + "\\n")
if command == "create":
    devices.append({"udid": "FFFFFFFF-AAAA-4AAA-AAAA-AAAAAAAAAAAA", "name": args[0], "state": "Shutdown"})
    print(devices[-1]["udid"])
for device in devices:
    if args and device["udid"] == args[0]:
        if command in ("boot", "shutdown"): device["state"] = {"boot": "Booted", "shutdown": "Shutdown"}[command]
        if command == "delete": devices = [d for d in devices if d is not device]
json.dump(devices, open(path, "w"))
"""
LOCKF = """#!/usr/bin/env python3
import fcntl, sys
try: fcntl.flock(int(sys.argv[-1]), fcntl.LOCK_EX | fcntl.LOCK_NB)
except BlockingIOError: sys.exit(75)
"""
AXE = """#!/bin/bash
echo "$*" >> "$STUB_ROOT/axe"
[[ "$*" != *missing* ]]
"""
XCODEBUILD = """#!/bin/bash
echo "xcodebuild $*" >> "$STUB_ROOT/calls"
echo "error: broken"
exit "${XCODEBUILD_EXIT:-0}"
"""


class IosSimTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve()
        self.home = self.root / "state"
        self.repo = self.root / "code/repo"
        self.repo.mkdir(parents=True)
        self.git("init", "-q")
        self.git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "init")
        stubs = self.root / "stubs"
        stubs.mkdir()
        for name, body in {"xcrun": XCRUN, "lockf": LOCKF, "axe": AXE, "xcodebuild": XCODEBUILD,
                           "xcbeautify": "#!/bin/bash\ncat\n", "simslim": '#!/bin/bash\necho "$1 $2" >> "$STUB_ROOT/slimmed"\nexit 1\n'}.items():
            (stubs / name).write_text(body)
            (stubs / name).chmod(0o755)
        self.env = {
            "HOME": str(self.root), "PATH": f"{stubs}:/usr/bin:/bin:/usr/sbin:/sbin", "STUB_ROOT": str(self.root),
            "IOS_SIM_HOME": str(self.home), "IOS_SIM_WAIT": "0", "IOS_SIM_AVAILABLE_MB": "50000", "IOS_SIM_SLIM": "0",
            "IOS_SIM_TMP": str(self.root / "tmp"),
        }
        self.devices()

    def git(self, *args: str):
        subprocess.run(["git", "-C", str(self.repo), *args], check=True, capture_output=True)

    def devices(self, *devices: tuple[str, str, str], booted_minutes_ago: int = 60):
        used = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() - booted_minutes_ago * 60))
        rows = [{"udid": udid(i), "name": n, "state": s, "lastUsedAt": used} for i, n, s in devices]
        (self.root / "devices.json").write_text(json.dumps(rows))

    def run_script(self, script: str, *args: str, cwd: Path | None = None, **env: str):
        return subprocess.run(["/bin/bash", str(SCRIPTS / script), *args], cwd=cwd or self.repo,
                              env={**self.env, **env}, capture_output=True, text=True)

    def calls(self) -> list[str]:
        path = self.root / "calls"
        return path.read_text().splitlines() if path.exists() else []

    def ledger(self, letter: str, gitdir: Path):
        self.home.mkdir(exist_ok=True)
        with (self.home / "simulators.tsv").open("a") as file:
            file.write(f"{udid(letter)}\t{gitdir}\tx\n")

    # Room

    def test_boots_when_there_is_room(self):
        self.devices(("A", "One", "Booted"), ("B", "Two", "Shutdown"))
        result = self.run_script("sim-boot.sh", "Two")
        self.assertEqual((result.returncode, result.stdout.strip()), (0, udid("B")), result.stderr)
        self.assertIn(f"boot {udid('B')}", self.calls())

    def test_full_or_short_of_memory_or_unreadable_boots_nothing(self):
        self.devices(("A", "One", "Booted"), ("B", "Two", "Booted"), ("C", "Three", "Shutdown"))
        full = self.run_script("sim-boot.sh", "Three")
        self.assertEqual(full.returncode, 75)
        self.assertIn("2 of 2 simulators are booted: One (no checkout); Two", full.stderr)
        short = self.run_script("sim-boot.sh", "Three", IOS_SIM_CAP="9", IOS_SIM_AVAILABLE_MB="5631")
        self.assertEqual(short.returncode, 75)
        self.assertIn("Only 5631 MB of memory is free", short.stderr)
        (self.root / "devices.json").unlink()
        self.assertEqual(self.run_script("sim-boot.sh", "Three").returncode, 75)
        self.assertEqual(self.calls(), [])

    def test_a_full_mac_sweeps_an_idle_simulator_to_make_room(self):
        self.devices(("A", "One", "Booted"), ("B", "Two", "Booted"), ("C", "Three", "Shutdown"))
        self.ledger("A", self.repo / ".git")
        self.assertEqual(self.run_script("sim-boot.sh", "Three").returncode, 0)
        self.assertEqual(self.calls()[:2], [f"shutdown {udid('A')}", f"boot {udid('C')}"])

    def test_the_boot_slot_is_exclusive(self):
        self.devices(("A", "One", "Shutdown"))
        (self.home / "locks").mkdir(parents=True)
        holder = subprocess.Popen(["bash", "-c", f'exec 8>>"{self.home}/locks/simulator-boot.lock"; lockf -s -t 0 8; echo held; read -r'],
                                  env=self.env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        self.addCleanup(holder.communicate)
        self.assertEqual(holder.stdout.readline(), "held\n")
        result = self.run_script("sim-boot.sh", "One")
        self.assertEqual(result.returncode, 75)
        self.assertIn("simulator-boot slot stayed busy", result.stderr)
        self.assertEqual(self.calls(), [])

    def test_only_a_simulator_a_checkout_made_is_slimmed(self):
        self.devices(("A", "Mine", "Shutdown"), ("B", "Theirs", "Shutdown"))
        self.ledger("A", self.repo / ".git")
        for name in ["Mine", "Theirs"]:
            self.assertEqual(self.run_script("sim-boot.sh", name, IOS_SIM_SLIM="1").returncode, 0)
        self.assertEqual((self.root / "slimmed").read_text(), f"on {udid('A')}\n")

    # A checkout's simulator

    def test_a_checkout_records_and_reuses_its_simulator(self):
        first = self.run_script("task-simulator.sh", "mine")
        self.assertEqual(first.returncode, 0, first.stderr)
        self.assertEqual(self.run_script("task-simulator.sh", "mine").stdout, first.stdout)
        self.assertEqual(self.calls(), ["create mine iPhone 17"])
        self.assertEqual((self.repo / ".git/ios-sim-simulators").read_text(), first.stdout)
        self.assertIn(f"{first.stdout.strip()}\t{self.repo}/.git\t", (self.home / "simulators.tsv").read_text())

    def test_outside_a_checkout_nothing_is_created(self):
        self.assertEqual(self.run_script("task-simulator.sh", "mine", cwd=self.root).returncode, 1)
        self.assertEqual(self.calls(), [])

    def test_shared_simulators_are_handed_out_and_never_created_or_recorded(self):
        self.home.mkdir()
        (self.home / "shared-simulators").write_text(
            f"{udid('A')} iphone One\n{udid('B')} iphone Two\n{udid('C')} ipad Pad")
        self.devices(("A", "One", "Booted"), ("B", "Two", "Shutdown"), ("C", "Pad", "Booted"))
        self.assertEqual(self.run_script("task-simulator.sh", "t").stdout.strip(), udid("B"))
        self.devices(("A", "One", "Shutdown"), ("B", "Two", "Booted"), ("C", "Pad", "Booted"))
        self.assertEqual(self.run_script("task-simulator.sh", "t").stdout.strip(), udid("B"))
        self.assertEqual(self.run_script("task-simulator.sh", "t", "iPad Pro").stdout.strip(), udid("C"))
        self.devices(("D", "Other", "Shutdown"))
        self.assertEqual(self.run_script("task-simulator.sh", "t").returncode, 1)
        self.assertEqual(self.calls(), [])
        self.assertFalse((self.home / "simulators.tsv").exists())

    def test_the_config_file_sets_what_the_environment_does_not(self):
        config = self.root / ".config/ios-sim/config"
        config.parent.mkdir(parents=True)
        config.write_text("# this Mac\nIOS_SIM_RECORD=other-simulators\nIOS_SIM_HOME=/nowhere\nPATH=/nowhere\n")
        self.assertEqual(self.run_script("task-simulator.sh", "mine").returncode, 0)
        self.assertTrue((self.repo / ".git/other-simulators").exists())
        self.assertTrue((self.home / "simulators.tsv").exists())

    # Sweep

    def test_sweep_stops_only_idle_recorded_simulators(self):
        self.devices(*((letter, letter, "Booted") for letter in "ABCD"))
        for letter in "ABC":
            self.ledger(letter, self.repo / ".git")
        (self.home / "simulator-use").mkdir()
        (self.home / "simulator-use" / udid("B")).touch()  # A helper just used B; a process names C; D is not ours.
        user = subprocess.Popen(["bash", "-c", "read -r", udid("C")], stdin=subprocess.PIPE)
        self.addCleanup(user.communicate)
        result = self.run_script("sim-sweep.sh")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls(), [f"shutdown {udid('A')}"])

    def test_sweep_leaves_a_simulator_that_just_booted(self):
        self.devices(("A", "One", "Booted"), booted_minutes_ago=2)
        self.ledger("A", self.repo / ".git")
        self.run_script("sim-sweep.sh")
        self.assertEqual(self.calls(), [])

    def test_sweep_deletes_a_simulator_only_when_its_checkout_is_gone(self):
        self.devices(("A", "One", "Shutdown"), ("B", "Two", "Shutdown"), ("C", "Three", "Shutdown"))
        self.ledger("A", self.repo / ".git/worktrees/gone")
        self.ledger("B", self.repo / ".git")
        self.ledger("C", self.root / "unmounted/repo/.git/worktrees/x")
        leftover = self.root / "tmp" / f"com.apple.CoreSimulator.SimDevice.{udid('A')}"
        leftover.mkdir(parents=True)
        (self.repo / ".git/worktrees").mkdir()
        self.run_script("sim-sweep.sh")
        self.assertEqual(self.calls(), [f"shutdown {udid('A')}", f"delete {udid('A')}"])
        self.assertFalse(leftover.exists())
        self.assertEqual([row.split("\t")[0] for row in (self.home / "simulators.tsv").read_text().splitlines()],
                         [udid("B"), udid("C")])

    # Build

    def test_build_output_must_stay_in_the_checkout(self):
        for outside in ["/tmp/dd", "../elsewhere", "build/../../x"]:
            result = self.run_script("xcb.sh", "-derivedDataPath", outside, "build")
            self.assertEqual(result.returncode, 64, outside)
        self.assertFalse((self.home / "locks/xcodebuild.lock").exists())
        self.assertEqual(self.run_script("xcb.sh", "-derivedDataPath", "build/iOS", "build").returncode, 0)
        allowed = self.root / "builds"
        self.assertEqual(self.run_script("xcb.sh", "-derivedDataPath", str(allowed / "a"), "build",
                                         IOS_SIM_BUILD_ROOT=str(allowed)).returncode, 0)

    def test_build_passes_on_the_exit_status(self):
        self.assertEqual(self.run_script("xcb.sh", "build", XCODEBUILD_EXIT="65").returncode, 65)

    def test_tests_boot_their_simulator_first_and_not_past_the_cap(self):
        self.devices(("A", "One", "Shutdown"))
        destination = ["-destination", "platform=iOS Simulator,name=One", "test"]
        self.assertEqual(self.run_script("xcb.sh", *destination).returncode, 0)
        self.assertEqual(self.calls()[0], f"boot {udid('A')}")
        self.assertIn(f"platform=iOS Simulator,id={udid('A')}", self.calls()[-1])
        self.devices(("A", "One", "Shutdown"), ("B", "Two", "Booted"), ("C", "Three", "Booted"))
        (self.root / "calls").unlink()
        self.assertEqual(self.run_script("xcb.sh", *destination).returncode, 75)
        self.assertEqual(self.calls(), [])

    # Drive

    def test_steps_run_as_commands_and_report_failure(self):
        self.devices(("A", "One", "Booted"))
        self.assertEqual(self.run_script("sim-ui.sh", "tap_id", "send", SIM_DEVICE="One").returncode, 0)
        self.assertIn(f"tap --id send --udid {udid('A')}", (self.root / "axe").read_text())
        missing = self.run_script("sim-ui.sh", "tap_id", "missing", SIM_DEVICE="One")
        self.assertEqual((missing.returncode, missing.stderr.strip()), (1, "MISSING id missing"))
        self.assertEqual(self.run_script("sim-ui.sh", "launch_app", SIM_DEVICE="One").returncode, 2)
        self.assertEqual(self.run_script("sim-ui.sh", "rm", SIM_DEVICE="One").returncode, 2)

    def test_finishing_does_not_boot(self):
        self.devices(("A", "One", "Shutdown"))
        self.assertEqual(self.run_script("sim-ui.sh", "sim_done", SIM_DEVICE=udid("A")).returncode, 0)
        self.assertEqual(self.calls(), [f"shutdown {udid('A')}"])


if __name__ == "__main__":
    unittest.main()
