from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MUST_FAIL = ROOT / "skills/verify/scripts/must-fail"


def run(cwd: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run([str(MUST_FAIL), *args], cwd=cwd, capture_output=True, text=True)


class MustFailTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.repo = Path(temporary.name)
        subprocess.run(["git", "init", "-q", str(self.repo)], check=True)
        (self.repo / "value.txt").write_text("good\n")
        subprocess.run(["git", "-C", str(self.repo), "add", "."], check=True)
        subprocess.run(
            ["git", "-C", str(self.repo), "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "init"],
            check=True,
        )
        self.check = ["--", "sh", "-c", "grep -q good value.txt || { echo 'value is bad'; exit 1; }"]

    def test_passing_check_is_rejected(self):
        result = run(self.repo, *self.check)
        self.assertEqual(result.returncode, 1)
        self.assertIn("the check passed", result.stderr)

    def test_failing_check_is_accepted(self):
        result = run(self.repo, "--", "false")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_failure_for_another_reason_is_rejected(self):
        result = run(self.repo, "--expect", "timeout", "--", "sh", "-c", "echo 'value is bad'; exit 1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("not for the expected reason", result.stderr)

    def test_patch_breaks_the_code_for_one_run_and_is_reverted(self):
        patch = self.repo / "break.diff"
        patch.write_text("--- a/value.txt\n+++ b/value.txt\n@@ -1 +1 @@\n-good\n+bad\n")
        result = run(self.repo, "--patch", "break.diff", "--expect", "value is bad", *self.check)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.repo / "value.txt").read_text(), "good\n")

    def test_patch_is_reverted_when_the_check_passes(self):
        patch = self.repo / "noop.diff"
        patch.write_text("--- a/value.txt\n+++ b/value.txt\n@@ -1 +1 @@\n-good\n+good enough\n")
        result = run(self.repo, "--patch", "noop.diff", *self.check)
        self.assertEqual(result.returncode, 1)
        self.assertEqual((self.repo / "value.txt").read_text(), "good\n")


if __name__ == "__main__":
    unittest.main()
