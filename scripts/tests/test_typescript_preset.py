from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PRESET = ROOT / "skills/encode/presets/typescript"
FIXTURES = Path(__file__).resolve().parent / "fixtures/typescript-preset"
NODE_MODULES = os.environ.get("BSTACK_TS_NODE_MODULES", "")
EXPECTED_IN_BAD = {
    "@typescript-eslint/no-explicit-any",
    "@typescript-eslint/consistent-type-assertions",
    "@typescript-eslint/no-non-null-assertion",
    "@typescript-eslint/no-unsafe-assignment",
    "@typescript-eslint/no-unsafe-member-access",
    "@typescript-eslint/no-unsafe-return",
    "@typescript-eslint/switch-exhaustiveness-check",
    "@typescript-eslint/no-unused-vars",
}


@unittest.skipUnless(
    NODE_MODULES and (Path(NODE_MODULES) / "typescript-eslint").is_dir(),
    "set BSTACK_TS_NODE_MODULES to a node_modules with eslint, typescript and typescript-eslint",
)
class TypeScriptPresetTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.work = Path(temporary.name)
        (self.work / "node_modules").symlink_to(Path(NODE_MODULES).resolve())
        for source in [*PRESET.iterdir(), *FIXTURES.iterdir()]:
            shutil.copy2(source, self.work / source.name)
        (self.work / "tsconfig.json").write_text(json.dumps({
            "extends": "./tsconfig.strict.json",
            "compilerOptions": {"target": "ES2022", "module": "ESNext", "moduleResolution": "Bundler",
                                "noEmit": True, "skipLibCheck": True, "types": []},
            "files": ["bad.ts", "good.ts"],
        }))

    def lint(self) -> dict[str, set[str]]:
        result = subprocess.run(
            ["node_modules/.bin/eslint", "--format", "json", "bad.ts", "good.ts"],
            cwd=self.work, capture_output=True, text=True,
        )
        self.assertIn(result.returncode, (0, 1), result.stderr)
        return {Path(f["filePath"]).name: {m["ruleId"] for m in f["messages"]} for f in json.loads(result.stdout)}

    def test_every_rule_fires_on_its_violation(self):
        self.assertEqual(self.lint()["bad.ts"], EXPECTED_IN_BAD)

    def test_legitimate_code_passes(self):
        self.assertEqual(self.lint()["good.ts"], set())

    def test_strict_tsconfig_rejects_only_the_bad_file(self):
        result = subprocess.run(["node_modules/.bin/tsc", "-p", "."], cwd=self.work, capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("bad.ts", result.stdout)
        self.assertNotIn("good.ts", result.stdout)


if __name__ == "__main__":
    unittest.main()
