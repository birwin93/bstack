// bstack encode preset for TypeScript. Each rule turns a design rule into a
// lint error. Spread it into the repository's own eslint.config.mjs:
//   import bstack from "<encode dir>/presets/typescript/eslint.config.mjs";
//   export default [...bstack, ...yourConfig];
import tseslint from "typescript-eslint";

export default tseslint.config({
  files: ["**/*.ts", "**/*.tsx", "**/*.mts", "**/*.cts"],
  extends: [tseslint.configs.base],
  languageOptions: { parserOptions: { projectService: true } },
  rules: {
    // Illegal states unrepresentable: no escape hatches out of the type system.
    "@typescript-eslint/no-explicit-any": "error",
    "@typescript-eslint/consistent-type-assertions": ["error", { assertionStyle: "never" }],
    "@typescript-eslint/no-non-null-assertion": "error",
    // Parse at the boundary: untyped data cannot flow into typed code.
    "@typescript-eslint/no-unsafe-assignment": "error",
    "@typescript-eslint/no-unsafe-member-access": "error",
    "@typescript-eslint/no-unsafe-argument": "error",
    "@typescript-eslint/no-unsafe-call": "error",
    "@typescript-eslint/no-unsafe-return": "error",
    // Model the domain: adding a variant breaks every switch that forgets it.
    "@typescript-eslint/switch-exhaustiveness-check": [
      "error",
      { considerDefaultExhaustiveForUnions: false, requireDefaultForNonUnion: true },
    ],
    // Subtract before you add: dead code fails the build.
    "@typescript-eslint/no-unused-vars": "error",
  },
});
