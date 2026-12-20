from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "skills/verify/scripts/compare-runs"


class CompareRunsTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.dir = Path(temporary.name)

    def compare(self, base: list[float], cand: list[float], *args: str) -> subprocess.CompletedProcess[str]:
        (self.dir / "a").write_text("\n".join(map(str, base)) + "\n")
        (self.dir / "b").write_text("\n".join(map(str, cand)) + "\n")
        return subprocess.run([str(SCRIPT), str(self.dir / "a"), str(self.dir / "b"), *args],
                              capture_output=True, text=True)

    def test_separated_ranges_are_a_measurable_win(self):
        result = self.compare([100, 102, 101, 103, 99], [80, 82, 81, 79, 83])
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("candidate is better by 19.8%", result.stdout)

    def test_higher_is_better_flips_the_direction(self):
        result = self.compare([100, 102, 101, 103, 99], [80, 82, 81, 79, 83], "--higher-is-better")
        self.assertEqual(result.returncode, 0)
        self.assertIn("candidate is worse", result.stdout)

    def test_overlapping_ranges_are_no_measurable_difference(self):
        result = self.compare([100, 90, 110, 95, 105], [96, 92, 99, 94, 101])
        self.assertEqual(result.returncode, 1)
        self.assertIn("no measurable difference", result.stdout)

    def test_a_single_run_is_too_few_trials(self):
        result = self.compare([100], [50])
        self.assertEqual(result.returncode, 1)
        self.assertIn("too few trials", result.stdout)


if __name__ == "__main__":
    unittest.main()
