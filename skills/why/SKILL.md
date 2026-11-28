---
name: why
description: "Use for 'why does X work this way', 'why we picked Y', design rationale, regressions, postmortems, or data-backed thresholds. Returns a cited read on decisions and tradeoffs. Use how for runtime behavior."
metadata:
  compatibility: Uses git and forge history when available, and connected tools discovered through bstack-runtime when that trail is thin.
---

# Why

Answer from the record, not the code. Read the commits and PR discussions that introduced the target and each later change. If that trail is thin, search the connected tools that **bstack-runtime** finds, such as the issue tracker, docs, chat, and error tracking, read-only. Cite what the authors wrote, mark your own inferences as inferences, and say what the record does not answer.
