---
name: verify
description: "Prove a change works with a check that runs and can fail, before calling it done. Use for any bug fix, feature, refactor, regression test or TDD request, measured speedup or benchmark, a repo with no scripted way to drive the app, or a race, retry or state machine that tests rarely reach (TLA+ or Lean 4)."
---

# Verify

A change is done when a check that can fail has run against the real artifact and passed. Reading the code, "it compiles", a mock's result, or your own summary is not a check.

## Before you edit

Name the check that will prove the change: a test, a command, a script that drives the app, a measurement, or a model check. If none exists, writing it is the first step.

Find the repository's required check commands in its README, AGENTS.md, CI config or package scripts. Run them before you change anything, so you know which failures were already there.

## Prove the check can fail

A check you never saw fail proves nothing. Use `scripts/must-fail` to show it:

```sh
<verify dir>/scripts/must-fail --expect "<the failure you mean>" -- <check command>
<verify dir>/scripts/must-fail --patch break.diff --expect "<the failure>" -- <check command>
```

It exits 0 only when the command fails, and with `--expect` only when the output names the intended failure. `--patch` applies a deliberate break for that one run and always reverts it.

- **Bug fix.** Reproduce the bug on the surface the user hit. Write one focused regression test at the closest boundary that can see it, and run it with `must-fail` before you touch production code. `--expect` names the root fault, the first wrong decision in the code, not the symptom where it surfaced. Then make the smallest fix there and rerun it green. Commit the test with the fix; the pasted `must-fail` run is the record that it was red. When a test is impractical (it needs production-only state, broad new harness setup, or timing), use the closest executable repro instead and say so.
- **A fix that adds a guard, retry, catch or default** where the symptom surfaced needs a test showing the guarded state is legitimate. Otherwise it hides the bug: find what produced the state.
- **New or changed test.** Break the behavior it claims to protect with `must-fail --patch`, such as a wrong value or a skipped effect. A test that still passes proves nothing: tighten it or delete it. Assert what callers can observe, with the expected value from the requirement, never computed by the code under test.
- **New check of any kind** (lint, model property, harness step). Show it failing on a broken variant with `--patch`, then passing on the real code.
- **Two fixes failed the same check.** Write the premise both assumed as a probe, a script or assertion that fails if the premise is false, and run it before a third fix.

## Run the real thing

Exercise the path a user takes: the UI, the CLI, the API, the built binary. Mock only what you cannot run locally. Capture the evidence: command output, screenshot, response body, exit code, the row written.

- **No scripted way to drive the app?** Build one per [the harness guide](references/harness.md). It writes a project-local `verify-<app>` skill.
- **A number you measured?** Vet it per [the measurement checklist](references/measure.md), and claim a difference only when `scripts/compare-runs` on the interleaved trials exits 0.
- **A rule that must hold for every input, or an operation that can be retried?** Write a property test per [the property test guide](references/property-tests.md): running twice equals once, a rerun after a crash at any step converges, round trips hold.
- **Ordering, races, retries, state machines, or a property that must hold for every input?** Use a model checker or proof per [the formal guide](references/formal.md). The [statechart tool](statechart/STATECHART.md) checks TLA+ models and Lean 4 proofs and draws them.

## Hand back

Report:

- the exact revision you checked, with `scripts/each-commit <base> -- <required checks>` passing on every commit of the branch. It runs each commit in a clean checkout. Do not use `git rebase --exec` for this: it exports `GIT_DIR`, so a test suite that makes its own git repos commits into yours;
- each check command and its result, pasted, with the failing-before run for a bug fix;
- what you could not verify, and why.

Never hand the user a check you could have run yourself.
