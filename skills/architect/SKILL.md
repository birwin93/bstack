---
name: architect
description: "Sketch types, signatures, and module structure before code, then stay in the loop while implementation fills in. Use for /architect, 'architect this', 'design this', or non-trivial work where jumping to code would lock in the wrong shape."
metadata:
  compatibility: Uses arena and bstack-runtime for large or contested designs. Works serially without delegated workers.
disable-model-invocation: true
---

# Architect

Before writing code, trace every system the change touches. Then sketch two different shapes for it (types, signatures, module boundaries). Pick the one where each piece of state has one owner, each task has one way to do it, and callers need to know least. Prefer the shape where an edit that looks right from one file is safe across the repository. Redesign instead of patching if workarounds repeat.

For a large or contested design, run the **arena** skill instead of sketching alone.
