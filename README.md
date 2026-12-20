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
  can fail. It covers failing-test-first bug fixes, the `must-fail` script,
  measurement, app harnesses, and formal checks with the statechart tool for
  TLA+ and Lean 4.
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
- [unslop](skills/unslop/SKILL.md) and
  [technical-writing](skills/technical-writing/SKILL.md) set the writing
  standard.

`.agents/skills/pstack-sync` is a repo-local maintainer skill for reviewing
upstream pstack changes. It is not part of the installed bundle.

## Install locally

Link the bundle into `~/.agents/skills`:

```sh
./scripts/link-skills.sh
```

Pass a skills directory as an argument to use another location. The installer
refuses to replace an existing skill with the same name. Symlinks keep a
development checkout current as this repository changes.

## Development

Run from the repository root:

```sh
python3 scripts/validate_skills.py
python3 scripts/check_markdown.py
python3 -m unittest discover -s scripts/tests
```
