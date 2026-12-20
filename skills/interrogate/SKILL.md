---
name: interrogate
description: "Use for \"interrogate\", \"adversarial review\", \"multi-model review\", \"challenge this\", \"stress test this code\", \"find blind spots\", \"tear this apart\", \"blast radius of X\" or \"what could this break\". Adversaries try to break a change or design, and only findings proven by a run survive."
---

# Interrogate

Adversaries try to break a change or a design. A finding survives only when a run proves it, and each surviving finding is a failing check or repro the change must answer. Report the findings. Do not apply fixes.

## Frame

The scope is what the user names. Otherwise it is the branch diff from its merge base with the base branch, through the working tree.

Restate the intent in your own words from the user's message, the commits and the PR description: what the change must do and must not break. Ask the user when the intent is unclear.

Name the one fact the change is safe because of, such as "this call only drops cache entries that are already dead". Most risky-looking changes stand or fall on one such fact.

## Fan out

Start independent adversaries, each in its own worktree with the scope's uncommitted changes copied in. Use different models when the host offers them, since different models find different bugs. Two or three is enough. Without delegation, play each adversary yourself in turn.

Adversaries write only repros and scratch files in their own worktrees. They never commit, push or change configuration. Give each the scope, the intent, the safety fact and this brief:

> Break this change. Prove each finding with a run against the real code: a failing test, a repro script, or command output that shows the wrong behavior. Look past the diff: callers, wire formats, stored data, other languages reading the same bytes, teardown and timing. Try to disprove the safety fact first. For a design or plan, run a prototype or probe the current tree. Report each finding with a title, the exact command, the output it printed, and the output the intent requires. Leave out anything you did not run, including style, naming and risks that need a future change to matter. No findings is a valid result.

## Verify

Rerun each finding's command yourself. Keep it when the output shows the failure and the failure breaks the intent. Drop the rest. Merge findings that share a root cause. Keep every verified finding from every adversary.

## Output

- **Intent**: the restatement.
- **Safety fact**: proven by a run, disproven, or unproven.
- **Findings**: for each, the command, its output, how it breaks the intent, and which adversaries found it. Write it as a check the fix must turn green. Say "no verified findings" when none survive.
- **Dropped**: for each adversary, the count of dropped findings and why.
