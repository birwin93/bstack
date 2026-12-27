from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "link-skills.sh"


class LinkSkillsTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        base = Path(temporary.name).resolve()
        self.repo = base / "repo"
        (self.repo / "scripts").mkdir(parents=True)
        shutil.copy2(SCRIPT, self.repo / "scripts/link-skills.sh")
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

    def run_link(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(self.repo / "scripts/link-skills.sh"), *args, str(self.target)],
            capture_output=True,
            text=True,
        )

    def entries(self) -> set[str]:
        return {path.name for path in self.target.iterdir()}

    def test_link_adds_missing_and_removes_stale_links_only(self):
        result = self.run_link()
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
        result = self.run_link("--dry-run")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("would remove: poteto-mode", result.stdout)
        self.assertIn("would remove: relative-gone", result.stdout)
        self.assertIn("would link: encode", result.stdout)
        self.assertNotIn("ios-simulators", result.stdout)
        self.assertEqual({path.name: os.path.islink(path) for path in self.target.iterdir()}, before)

    def test_second_run_changes_nothing(self):
        self.run_link()
        result = self.run_link()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("removed", result.stdout)
        self.assertNotIn("linked: ", result.stdout.replace("already linked: ", ""))

    def test_conflict_with_a_real_folder_is_reported_and_kept(self):
        (self.target / "encode").mkdir()
        result = self.run_link()
        self.assertEqual(result.returncode, 1)
        self.assertIn("conflict", result.stderr)
        self.assertTrue((self.target / "encode").is_dir())
        self.assertFalse((self.target / "encode").is_symlink())
        self.assertNotIn("poteto-mode", self.entries())

    def test_dry_run_on_a_missing_directory_creates_nothing(self):
        missing = self.target.parent / "not-yet"
        result = subprocess.run(
            [str(self.repo / "scripts/link-skills.sh"), "--dry-run", str(missing)],
            capture_output=True,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("would link: verify", result.stdout)
        self.assertFalse(missing.exists())

    def run_default(self, *args: str) -> subprocess.CompletedProcess[str]:
        self.home = self.target.parent / "home"
        self.home.mkdir(exist_ok=True)
        return subprocess.run(
            [str(self.repo / "scripts/link-skills.sh"), *args],
            capture_output=True,
            text=True,
            env={"HOME": str(self.home), "PATH": os.environ["PATH"]},
        )

    def test_default_links_into_the_agents_and_claude_folders(self):
        self.assertEqual(self.run_default("--dry-run").returncode, 0)
        self.assertEqual(list(self.home.iterdir()), [])
        result = self.run_default()
        self.assertEqual(result.returncode, 0, result.stderr)
        for folder in (".agents/skills", ".claude/skills"):
            self.assertEqual(os.readlink(self.home / folder / "verify"), str(self.skills / "verify"))

    def test_one_folder_linked_to_the_other_is_done_once(self):
        agents = self.target.parent / "home/.agents/skills"
        agents.mkdir(parents=True)
        (self.target.parent / "home/.claude").symlink_to(agents.parent)
        result = self.run_default()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.count("linked: verify"), 1)
        self.assertIn("same folder as above", result.stdout)

    def test_a_skill_linked_through_the_other_folder_is_not_a_conflict(self):
        home = self.target.parent / "home"
        (home / ".agents/skills").mkdir(parents=True)
        (home / ".claude/skills").mkdir(parents=True)
        (home / ".agents/skills/verify").symlink_to(self.skills / "verify")
        (home / ".claude/skills/verify").symlink_to("../../.agents/skills/verify")
        result = self.run_default()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(os.readlink(home / ".claude/skills/verify"), "../../.agents/skills/verify")

    def test_a_conflict_in_one_folder_does_not_stop_the_other(self):
        (self.target.parent / "home/.agents/skills/verify").mkdir(parents=True)
        self.assertEqual(self.run_default().returncode, 1)
        self.assertTrue((self.home / ".claude/skills/verify").is_symlink())


if __name__ == "__main__":
    unittest.main()
