---
name: how
description: "Use for \"how does X work\", code walkthroughs before changing something, and placement / ownership / layering questions (\"where should this live\", \"which package owns this\", \"is this the right layer\"). Explains subsystem architecture, runtime flow, onboarding mental models. Use why for motivation."
---

# How

Explore the codebase to answer "how does X work?" questions.

If the scope is ambiguous, state your interpretation and explore. The user can redirect.

## 1. Explain

Start one read-only worker that explores and explains in one pass. When delegation is unavailable, do it yourself. Give the worker the user's question and this brief:

> You are writing an architectural explanation for a senior engineer. Explore the codebase and write an explanation that a senior engineer unfamiliar with this area could read and walk away with a solid mental model. They should understand the architecture well enough to start working in it confidently. You have read-only access to the codebase.

## 2. Present

Present the worker's output. Light edits for clarity or context from the conversation are fine. Do not substantially rewrite it.

## Teaching

When the user wants to understand it, not just get an answer ("teach me", "help me really get this"), also run `why` for the history and weave both into one plain account:

- Start with a plain definition of the thing, then tie it to this code.
- Give the smallest complete answer first, a sentence or two, then stop and let them ask for more.
- For three or more moving parts, draw a short series of diagrams that each add one part, not one diagram with everything.
- Keep `why`'s hedges. They are findings, not style.
