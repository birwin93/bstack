---
name: encode
description: "Turn a rule or a repeated mistake into a type, lint, test or CI check that fails on the mistake, then delete the prose it replaces. Use for /encode, /correct, /no-prose, 'stop agents doing X', a lesson worth keeping after a task, a 'do not remove' comment, or auditing AGENTS.md, rules and skills for text a check could enforce."
---

# Encode

A rule in prose is a hope. A check that fails on the mistake is a guarantee. Move rules from text into the code, and keep prose only for judgment no check can decide.

## Find what to encode

Take the input in front of you:

- **A repeated mistake.** Look at recent commits, reverts, review comments and workaround comments in scope. Two cited occurrences make a mistake class. One occurrence gets fixed, and its rule waits as a candidate.
- **Agent-facing prose.** List each claim in `AGENTS.md`, `CLAUDE.md`, rule files and skills in scope. Classify it: restates code, mechanically enforceable, or judgment.
- **A lesson from this task.** A correction the user gave, a quirk you had to discover, or a check that was skipped. Keep it only if it will hold in six months and changes what a future agent does.
- **A constraint comment** such as `do not remove` or `talk to X before changing`. The constraint is the rule.

Use only this repository and this task as evidence. Never scan other projects or chats.

## Pick the strongest enforcement

Try these in order. Write down why a stronger level does not fit before you move down.

1. **Architecture.** Give state one owner and each task one path. Make internals unreachable. Derive repeated lists from one source.
2. **Types.** Make the invalid state unrepresentable. Derive types from the owning schema.
3. **Lint or CI check.** Scope it to the affected paths. The error message names the supported replacement. Reject new violations without hiding old ones in an unowned baseline.
4. **Behavior test.** Assert what callers can observe, so the test fails when the behavior breaks and survives internal changes.
5. **Prose.** Only for judgment no check can decide. Put it in the narrowest file that applies, with an example of the failure.

## Start from the presets

For TypeScript, adopt [the preset](presets/typescript/) before writing custom rules. Its lint config and strict `tsconfig` reject `any`, `as` casts, non-null `!`, untyped data flowing past a parse, a `switch` that misses a union variant, and unused code. Spread `eslint.config.mjs` into the repository's config and extend `tsconfig.strict.json`, then fix or baseline what it finds. For other languages, turn on the same checks in the strict type checker and linter the repository already uses, and prove each one.

Replacing an API? In the same change, add a lint ban on the old one whose message names the new one, such as `no-restricted-imports` or `no-restricted-syntax`. Migrate every caller until the ban passes, then delete the old API. Do not keep compatibility shims for internal callers.

## Prove it

For every new check, show four runs:

- a real past defect, or a faithful fixture of it, fails for the intended reason (use the `verify` skill's `must-fail` script);
- the same mistake written another way also fails, or the report says the check misses it;
- the corrected code passes;
- a legitimate contrasting case passes.

Run the same command locally and in CI. If CI wiring is out of scope, say the check is local only.

Then delete the prose the check replaced. Never leave the rule written beside the check. Keep operational, security and policy rules until a real check enforces them.

Exceptions live on the offending code with a reason, an owner and an expiry date. Never invent an approval.

## Prose that survives

Shrink always-on files such as `AGENTS.md` to what checks cannot catch. When the text is long enough to matter, test it: run one or two real tasks at least three times with the text and without it, in fresh isolated runs, and grade with deterministic checks. Delete text that changes no outcome.

## Report

For each rule: the evidence, the level chosen and why stronger levels did not fit, the check command with its failing and passing runs, and what is still prose or not yet in CI.

Security changes, broad CI policy changes and edits to installed or shared skill copies need the user's explicit approval.
