# bstack

`bstack` is a small, host-neutral skill bundle for agents that write code. It
started as a port of Lauren Tan's
[`pstack`](https://github.com/cursor/plugins/tree/main/pstack) engineering
workflows and is now centered on verifiable code: a change is done when a check
that can fail has run and passed, and a rule worth keeping becomes a check
instead of more prose.

The initial source snapshot came from `cursor/plugins` commit
`b9ddc83c32972210b8a94d389130713e8eed346e` and remains available under the
MIT license in [LICENSE](LICENSE).

## Goals

- Work in any Agent Skills client: Codex, Claude Code, Cursor, BillyBot and
  others. Skills name no host-specific tool or model.
- Prefer checks that run over agents reviewing agents.
- Keep each skill short. A skill loads a reference file only when the task
  needs it.

## Skills

The core:

- [verify](skills/verify/SKILL.md) proves a change with a check that runs and
  can fail. It prefers types and lint, real end-to-end runs, property tests,
  deterministic evals and formal models over piles of unit tests, and covers
  the `must-fail` script, measurement, app harnesses, and the statechart tool
  for TLA+ and Lean 4.
- [encode](skills/encode/SKILL.md) turns a rule or a repeated mistake into a
  type, lint, test or CI check, proves it fails on the mistake, and deletes the
  prose it replaces.
- [interrogate](skills/interrogate/SKILL.md) sends adversaries to break a
  change. Only findings proven by a run survive.

Utilities:

- [how](skills/how/SKILL.md) explains how code works, and teaches it when asked.
- [why](skills/why/SKILL.md) explains why code is the way it is, from the record.
- [recall](skills/recall/SKILL.md) rebuilds recent working context.
- [grill-me](skills/grill-me/SKILL.md) interviews you until a plan is settled.
- [bro](skills/bro/SKILL.md) rewrites the last reply in plain words.
- [designer](skills/designer/SKILL.md) sets the rules for app screens, how
  to review one and how to run a design pass.
- [unslop](skills/unslop/SKILL.md) and
  [technical-writing](skills/technical-writing/SKILL.md) set the writing
  standard.

The `ios-sim` skill, for building Apple apps and running iOS simulators, lives with
its scripts in [ios-sim](https://github.com/justbecauselabs/ios-sim).

`.agents/skills/pstack-sync` is a repo-local maintainer skill for reviewing
upstream pstack changes. It is not part of the installed bundle.

## Install locally

Link this checkout's skills into `~/.agents/skills` and `~/.claude/skills`:

```sh
./scripts/link-skills.sh --dry-run   # list what it would link and remove
./scripts/link-skills.sh
```

It links each skill that is missing, and removes links that point into this
checkout's `skills/` folder at a skill that no longer exists. It never touches
real folders, files, or links that point anywhere else, and it refuses to
replace an existing skill with the same name. Pass one or more
directories as arguments to use those instead. Symlinks keep the checkout current as this
repository changes.

## Development

Run from the repository root:

```sh
python3 scripts/validate_skills.py
python3 scripts/check_markdown.py
python3 -m unittest discover -s scripts/tests
```
