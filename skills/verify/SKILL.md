---
name: verify
description: "Prove a change works with a check that runs and can fail, before calling it done. Use for any bug fix, feature, refactor or regression, a request for tests, a measured speedup or benchmark, a prompt or agent change that needs an eval, a repo with no scripted way to drive the app, or a race, retry or state machine (TLA+ or Lean 4)."
---

# Verify

A change is done when a check that can fail has run against the real artifact and passed. Reading the code, "it compiles", a mock's result, or your own summary is not a check.

## Pick the strongest check

Before you edit, name the check that will prove the change. Take the first that fits:

1. **Make it impossible.** A type or lint rule that rejects the bad state at build time beats any test. Use the **encode** skill.
2. **Run the real thing.** Drive the path a user takes, the UI, the CLI, the API, the built binary, and capture the evidence: output, screenshot, response body, exit code, the row written. No scripted way to drive the app? Build one per [the harness guide](references/harness.md).
3. **Every input, not examples.** A rule that must hold for all inputs, or an operation that can be retried, gets a property test per [the property test guide](references/property-tests.md): running twice equals once, a rerun after a crash at any step converges, round trips hold.
4. **Every order.** Races, retries, state machines and ordering bugs get a model checker or proof per [the formal guide](references/formal.md). The [statechart tool](statechart/STATECHART.md) checks TLA+ models and Lean 4 proofs and draws them.
5. **Agent and prompt changes.** Grade outputs with deterministic checks (exit codes, schemas, assertions on the built artifact) over at least three runs per variant against an unchanged control. Use a judge model only for what no check can decide, and blind it to which variant is which.
6. **A number.** Vet it per [the measurement checklist](references/measure.md), and claim a difference only when `scripts/compare-runs` on the interleaved trials exits 0.

An example-based unit test is the last resort, for logic that lives in a pure function no stronger check reaches. Do not add unit tests to raise coverage or to restate what types and the end-to-end run already prove. Extend an existing test before writing a new one.

Find the repository's required check commands in its README, AGENTS.md, CI config or package scripts. Run them before you change anything, so you know which failures were already there.

## Prove the check can fail

A check you never saw fail proves nothing. Use `scripts/must-fail` to show it:

```sh
<verify dir>/scripts/must-fail --expect "<the failure you mean>" -- <check command>
<verify dir>/scripts/must-fail --patch break.diff --expect "<the failure>" -- <check command>
```

It exits 0 only when the command fails, and with `--expect` only when the output names the intended failure. `--patch` applies a deliberate break for that one run and always reverts it.

- **Bug fix.** Reproduce the bug on the surface the user hit, with the strongest check from the list above: a type error, a harness drive, a property, a model counterexample. Run it with `must-fail` before you touch production code. `--expect` names the root fault, the first wrong decision in the code, not the symptom where it surfaced. Then make the smallest fix there and rerun it green. Keep the repro as a permanent check when it is cheap to rerun. The pasted `must-fail` run is the record that it was red.
- **A fix that adds a guard, retry, catch or default** where the symptom surfaced needs a check showing the guarded state is legitimate. Otherwise it hides the bug: find what produced the state.
- **Any new or changed check** (test, property, lint, model, harness step). Break the behavior it claims to protect with `must-fail --patch`, such as a wrong value or a skipped effect. A check that still passes proves nothing: tighten it or delete it. Assert what callers can observe, with the expected value from the requirement, never computed by the code under test.
- **Two fixes failed the same check.** Write the premise both assumed as a probe, a script or assertion that fails if the premise is false, and run it before a third fix.

## Hand back

Report:

- the exact revision you checked, with `scripts/each-commit <base> -- <required checks>` passing on every commit of the branch. It runs each commit in a clean checkout. Do not use `git rebase --exec` for this: it exports `GIT_DIR`, so a test suite that makes its own git repos commits into yours;
- each check command and its result, pasted, with the failing-before run for a bug fix;
- what you could not verify, and why.

Never hand the user a check you could have run yourself.
