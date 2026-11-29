# 4. Design before planning

Choose the types, boundaries and interaction before committing to a sequence of implementation steps. A plan organizes known work; an unresolved design needs exploration.

Use [architect](../../skills/architect/SKILL.md) to trace every system the change touches, then sketch two shapes with types, signatures and module boundaries. It picks the one where each piece of state has one owner, each task has one way to do it, and callers need to know least. A large or contested design runs arena instead. If you want to see the design before any code, say so in the prompt. When the same workaround keeps coming back, it redesigns instead of patching.

```text
/architect design the refund state and service boundary. Show public types,
error handling and the simplest caller. Show me the design before any code.
```

Use [arena](../../skills/arena/SKILL.md) when several plausible designs need comparison. Independent candidates work from shared grounding into separate outputs; the picker uses a task-specific rubric. A read-only judge from a different model vendor scores them too. When no model from another vendor can run, the picker skips the judge and says so. Use [swarm](../../skills/swarm/SKILL.md) for independent subtasks whose results should be combined. These serve different needs; additional agents are useful only when the task benefits from their work.

Use [interrogate](../../skills/interrogate/SKILL.md) to challenge a design or diff. Adversaries try to break it with runs against the real code. A finding survives only when rerunning its command shows a failure that breaks the intent. The report lists what each adversary dropped and why, and applies nothing. Use [blast-radius](../../skills/blast-radius/SKILL.md) to identify affected callers and consumers before a boundary changes.

## Try the uncertain part

For a new interaction, use Poteto Mode's [prototype](../../skills/poteto-mode/playbooks/prototype.md) with fixture data. Show the interaction and learn from it before production implementation. For an unfamiliar technology, ask for a short tutorial and one concrete experiment first. When adapting an existing design, [redesign from first principles](../../skills/principle-redesign-from-first-principles/SKILL.md) prevents another special case from concealing a broken premise.

Once the shape is clear, sequence independently verifiable units. Poteto Mode's [planning playbook](../../skills/poteto-mode/playbooks/multi-phase-plan.md) ties each unit to proof and stops before execution until you say go. [Figure it out](../../skills/figure-it-out/SKILL.md) can create an auditable playbook when no narrower one fits.

[Next: build and clean](05-build-and-clean.md)
