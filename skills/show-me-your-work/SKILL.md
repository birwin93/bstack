---
name: show-me-your-work
description: "Keep a reviewable decision trail for long-running or unattended work: a TSV log with one row per decision (what, why, evidence, result). Local by default. Commit it when a reviewer needs the trail to trust the result. Use for /show-me-your-work, autonomous or multi-phase runs, or work a human reviews after stepping away."
metadata:
  compatibility: Uses bstack-runtime for optional current-task history and independent review. The TSV helper requires a POSIX shell.
---

# Show me your work

Keep one canonical log per run. Each run has one writer.

## The format

A single TSV file, one row per decision. Cells stay single-line. Evidence is a pointer, not prose.

Copy `references/decision-log-template.tsv` (the header row) to start a clean log. Columns:

- **ts.** ISO8601 timestamp.
- **phase.** The phase or workstream.
- **decision.** What was chosen or done, one line.
- **why.** The reason in plain words. If a principle drove it, say it plainly, not as a jargon tag.
- **evidence.** A link or path that proves it: commit SHA, PR number, `file:line`, or an artifact, trace, or screenshot path. Never a paragraph.
- **result.** The outcome or predicate state: `tests green`, `reverted`, `pixel-diff 0`, `INCONCLUSIVE`, `open`.

An example, plain-spoken so a reviewer reads it at a glance.

```
ts	phase	decision	why	evidence	result
2026-05-24T09:02:00Z	frame	counted the work first, about 100 components and roughly 75 hours	wanted to know the size before starting a long run	commit 3a9f1c2	found 5 things to sort out before starting
2026-05-24T09:40:00Z	harness	took screenshots of the old version before changing anything	so we can compare old against new and catch any visual change	scripts/snapshot.sh, baseline/	saved 120 reference screenshots
2026-05-24T11:15:00Z	widget	moved the widget styles over without changing how it looks	keep the change small and the result identical	commit 7c21e0a, pixel-diff 0	looks identical, tests pass
2026-05-24T12:30:00Z	widget	threw out a helper's work because its screenshots were blank	checked the real files instead of trusting its summary	worktree reset	reverted, tightened the instructions for next time
```

## Logging a row

Write each entry the way you'd tell a teammate what you did. Plain words, concrete actions, no AI speak or abstract jargon (the **unslop** skill applies to log text too).

Use the helper `scripts/log.sh <logfile> <phase> <decision> <why> <evidence> <result>`. It stamps `ts`, writes the header on first use, strips stray tabs/newlines, and prefixes any cell starting with `=`, `+`, `-`, or `@` with a single quote. A bare `printf` appending a row works too, but mind those same bytes if cells come from generated or user-supplied text.

Log decision points and checkpoints, not every action: a fork chosen, a unit completed with its verification result, a pivot or revert with its trigger, a blocker surfaced, a gate fixed. For loop runs, one row per iteration. Skip the trivial and self-evident.

A run is one agent conversation, including later turns and summaries. A pickup,
replacement agent, or new chat starts a new run with a unique agent or task ID.
Choose `.audit/<task-slug>/<run-id>.tsv` before the first write and keep that
path across turns. Only that run writes that file. Its first row has phase
`start`; use `start` for nothing else. Name the run in that row's evidence.

Never let concurrent runs append to the same file. Start rows cannot establish
ownership when writes interleave. A replacement starts its own file and links
the previous run's log in its start evidence. Preserve an existing shared or
legacy log as historical evidence; do not claim its rows belong to this run.
If a task needs a combined view, one designated writer may build a separate
index linking each run's source log. Audit the source logs, not inferred
segments in the combined view.

## Where it lives

By default the log is a working artifact, not committed. Keep it at `.audit/<task-slug>/<run-id>.tsv` and leave it out of git. A private `decisions.tsv` in an isolated work directory is also valid when exactly one run owns it; a replacement must use a new path.

Commit it only when the work is ambitious enough that a reviewer needs the trail to trust the result.

## Rules

- Append-only. A wrong call gets a new row that supersedes it. Never edit or delete history.
- Prefer evidence produced by committed scripts over hand-made one-offs (the **encode-lessons-in-structure** principle skill).

## Audit the log against the transcript

At the end of the run, load **bstack-runtime** and use its current-task
`history` capability to check this run's rows against what happened. If history
is unavailable, use the visible conversation and direct artifacts. Never scan
unrelated projects or conversations.

Select the file owned by this run and verify its `start` evidence identifies
this conversation. Do not infer ownership from adjacent rows in a shared log.

- Check that every row maps to a real decision or action.
- Check that each evidence pointer resolves and supports its claim.
- Append missing forks, pivots, or abandoned approaches that shaped the work.

Correct the log, not the story. Never edit or remove a row, even an invented
one. Append a correction that points to the wrong row by its timestamp and run,
states what happened, and provides real evidence. Audit only this run's file.
If this run's work shows a row in another run's log is wrong, append the
correction to this run's own file and link the other file, timestamp, and run.
Never write into another run's log.

## Cross-model review of the trail

Before handing back, start one independent read-only reviewer through **bstack-runtime** using the `critic` role when delegation is available. Prefer a `critic` route on another vendor's model than the one that did the work. The reviewer reads the audit trail and current-task history, then flags what the user should scrutinize. When delegation is unavailable, perform the audit directly and disclose that independent review was unavailable.

- Decisions logged with weak or absent evidence.
- Verification steps skipped or claimed without proof in the transcript.
- Choices that look risky in hindsight (premature, scope-creeping, papering over a symptom).
- Gaps the user would otherwise miss on a casual skim.

Every reply for a run that produced a trail ends with an "Attention" section. Lead with the reviewer's model on its own line (`reviewed by <model>`), then list each flag pointing to specific rows or moments. "No flags" is a valid value. The model name is not.

## Reviewing the trail

Read top to bottom, follow the evidence pointers, spot-check. GitHub renders a committed TSV as a table. `column -s$'\t' -t decisions.tsv` renders it in a terminal.

## Composing this skill

Other skills route their audit trail here instead of inventing one. Reference it by name and let it own the format. Don't restate the columns.
