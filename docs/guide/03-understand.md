# 3. Understand before editing

An investigation can end with an answer. It does not imply implementation authority. Select the question you need answered:

| Question | Skill |
| --- | --- |
| What does this code do at runtime? | [how](../../skills/how/SKILL.md) |
| What led to this design? | [why](../../skills/why/SKILL.md) |
| How should I read this finished change? | [teach](../../skills/teach/SKILL.md) |
| What recent context exists on this topic? | [recall](../../skills/recall/SKILL.md) |
| What happened in this chat while I was away? | [ketchup](../../skills/ketchup/SKILL.md) |
| Show me what happened as a short video | [ketchup-video](../../skills/ketchup-video/SKILL.md) |
| Can you simplify the last reply? | [bro](../../skills/bro/SKILL.md) |

```text
/how explain this refund path, including data writes and error boundaries.
Read only. Show where the observable result is produced.
```

```text
/why why did we choose this timeout? Search accessible history and connected
sources. Separate recorded evidence, inference and missing access.
```

**how** starts one read-only worker that explores the code and writes the explanation, or does it directly when delegation is unavailable. **why** answers from the record, not the code. It reads the commits and PR discussions behind the code, and searches connected tools when that trail is thin. It cites what the authors wrote, marks its own inferences, and says what the record does not answer. A missing chat or observability connection is a coverage gap; it is not a reason to invent a rationale.

## Reconstruct context deliberately

Use recall before interpreting a report whose history you have lost. Limit it to the named topic and accessible task history. Do not imply access to every workspace or conversation. For a paused engineering task, Poteto Mode's [session pickup](../../skills/poteto-mode/playbooks/session-pickup.md) reconstructs branch, artifacts, current state and next work.

The [investigation playbook](../../skills/poteto-mode/playbooks/investigation.md) traces a concrete question to evidence. When the answer will guide a change, translate it into what to preserve, change, avoid and recheck. That makes the next [design](04-design.md) grounded in observed constraints.

[Next: design](04-design.md)
