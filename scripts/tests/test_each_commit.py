from __future__ import annotations

import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "skills/verify/scripts/each-commit"


def git(repo: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "-C", str(repo), "-c", "user.name=t", "-c", "user.email=t@t", *args],
        check=True, capture_output=True, text=True,
    ).stdout


class EachCommitTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.repo = Path(temporary.name).resolve() / "repo"
        self.repo.mkdir()
        git(self.repo, "init", "-q")
        self.commit("good\n", "base")
        self.base = git(self.repo, "rev-parse", "HEAD").strip()

    def commit(self, value: str, message: str):
        (self.repo / "value.txt").write_text(value)
        git(self.repo, "add", ".")
        git(self.repo, "commit", "-qm", message)

    def run_check(self, *command: str, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(SCRIPT), self.base, "--", *command],
            cwd=self.repo, capture_output=True, text=True, env=env,
        )

    def test_names_the_commit_that_fails(self):
        self.commit("bad\n", "break it")
        self.commit("good\n", "fix it")
        result = self.run_check("grep", "-q", "good", "value.txt")
        self.assertEqual(result.returncode, 1)
        self.assertIn("FAIL", next(line for line in result.stdout.splitlines() if "break it" in line))
        self.assertTrue(next(line for line in result.stdout.splitlines() if "fix it" in line).startswith("pass"))

    def test_all_green_passes_and_leaves_no_worktrees(self):
        self.commit("good again\n", "still good")
        result = self.run_check("grep", "-q", "good", "value.txt")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(len(git(self.repo, "worktree", "list").splitlines()), 1)

    def test_a_check_that_commits_cannot_touch_the_real_repository(self):
        self.commit("good, next\n", "next")
        head = git(self.repo, "rev-parse", "HEAD")
        env = {**os.environ, "GIT_DIR": str(self.repo / ".git"), "GIT_WORK_TREE": str(self.repo)}
        result = self.run_check(
            "sh", "-c", 'test -z "${GIT_DIR:-}" && git init -q inner && git -C inner commit -q --allow-empty -m x',
            env=env,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(git(self.repo, "rev-parse", "HEAD"), head)


if __name__ == "__main__":
    unittest.main()
