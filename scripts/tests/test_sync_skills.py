from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "sync-skills.sh"


class SyncSkillsTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        base = Path(temporary.name).resolve()
        self.repo = base / "bstack"
        (self.repo / "scripts").mkdir(parents=True)
        shutil.copy2(SCRIPT, self.repo / "scripts/sync-skills.sh")
        self.skills = self.repo / "skills"
        for name in ("verify", "encode"):
            (self.skills / name).mkdir(parents=True)
            (self.skills / name / "SKILL.md").write_text(f"---\nname: {name}\n---\n")
        self.target = base / "agent-skills"
        self.target.mkdir()
        self.other = base / "other-repo/skills/ios-simulators"
        self.other.mkdir(parents=True)

        (self.target / "verify").symlink_to(self.skills / "verify")
        (self.target / "poteto-mode").symlink_to(self.skills / "poteto-mode")
        (self.target / "relative-gone").symlink_to(os.path.relpath(self.skills / "arena", self.target))
        (self.target / "ios-simulators").symlink_to(self.other)
        (self.target / "dangling-elsewhere").symlink_to(base / "missing/skill")
        (self.target / "design-canvas").mkdir()
        (self.target / "design-canvas/SKILL.md").write_text("own skill\n")

    def run_sync(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(self.repo / "scripts/sync-skills.sh"), *args, str(self.target)],
            capture_output=True,
            text=True,
        )

    def entries(self) -> set[str]:
        return {path.name for path in self.target.iterdir()}

    def test_sync_adds_missing_and_removes_stale_bstack_links_only(self):
        result = self.run_sync()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.entries(),
            {"verify", "encode", "ios-simulators", "dangling-elsewhere", "design-canvas"},
        )
        self.assertEqual(os.readlink(self.target / "encode"), str(self.skills / "encode"))
        self.assertIn("removed: poteto-mode", result.stdout)
        self.assertIn("removed: relative-gone", result.stdout)
        self.assertIn("linked: encode", result.stdout)

    def test_dry_run_lists_changes_and_touches_nothing(self):
        before = {path.name: os.path.islink(path) for path in self.target.iterdir()}
        result = self.run_sync("--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("would remove: poteto-mode", result.stdout)
        self.assertIn("would remove: relative-gone", result.stdout)
        self.assertIn("would link: encode", result.stdout)
        self.assertNotIn("ios-simulators", result.stdout)
        self.assertEqual({path.name: os.path.islink(path) for path in self.target.iterdir()}, before)

    def test_second_run_changes_nothing(self):
        self.run_sync()
        result = self.run_sync()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("removed", result.stdout)
        self.assertNotIn("linked: ", result.stdout.replace("already linked: ", ""))

    def test_conflict_with_a_real_folder_is_reported_and_kept(self):
        (self.target / "encode").mkdir()
        result = self.run_sync()
        self.assertEqual(result.returncode, 1)
        self.assertIn("conflict", result.stderr)
        self.assertTrue((self.target / "encode").is_dir())
        self.assertFalse((self.target / "encode").is_symlink())
        self.assertNotIn("poteto-mode", self.entries())

    def test_dry_run_on_a_missing_directory_creates_nothing(self):
        missing = self.target.parent / "not-yet"
        result = subprocess.run(
            [str(self.repo / "scripts/sync-skills.sh"), "--dry-run", str(missing)],
            capture_output=True,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("would link: verify", result.stdout)
        self.assertFalse(missing.exists())


if __name__ == "__main__":
    unittest.main()
