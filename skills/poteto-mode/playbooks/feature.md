### Feature

**You own the design. Plan, review, verify.**

1. Trace the affected subsystem.
2. `architect` for the shape. Name the data shape and organizing structure per **principle-model-the-domain** before anyone writes logic.
3. Decide how to split the work. Independent files, services, or layers can run in parallel. Shared writes serialize, or split the target per **separate-before-serializing-shared-state**. Code-coupled work (one feature, one migration) goes to one owner.
4. Implement it yourself or delegate it when a separate context pays, for example parallel slices or a long mechanical change. A delegated worker uses your configured feature model (default `fast-code`) and gets file paths, the named data shape, and success criteria. When the shapes really diverge and one attempt would lock in the wrong one, the **arena** skill is available. Surgical edits. Re-ground against the source for upstream-derived files. Port shared-primitive improvements to all consumers and verify each.
5. Verify on the matching surface. "Inconclusive" or wrong-surface is not a pass. Flag it.
6. Sequence the work into small, ordered, verifiable units per **sequence-verifiable-units**.
7. If the design is contested, `interrogate` before shipping.
8. Run **Opening a PR** only when the user authorized publication. Otherwise report the verified local change.

**Reply:** what you built, what you chose and why, open decisions. Tables for design alternatives.
