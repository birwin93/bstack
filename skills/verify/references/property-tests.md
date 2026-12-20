# Property tests

Write a property test when a rule must hold for every input or every order of steps, not just the cases you thought of. Use the repository's property library: fast-check for TypeScript, Hypothesis for Python, SwiftCheck or a seeded loop for Swift. Prove each property can fail with `must-fail --patch` on a broken variant.

## Running twice equals running once

Any command, migration, sync, lifecycle step or job handler that can be retried or rerun after a crash:

```ts
fc.assert(fc.property(arbitraryState, (state) => {
  const once = apply(state);
  expect(apply(once)).toEqual(once);
}));
```

## Crash at every step, then rerun

For a multi-step operation, stop it after step `k` for every `k`, keep what it left behind (locks, temp files, half-written records), run it again from the start, and assert the end state equals one clean run. A stale leftover the rerun cannot recognize fails this test.

```python
@given(st.integers(min_value=0, max_value=len(STEPS)))
def test_rerun_after_crash_converges(k):
    world = fresh_world()
    run(world, stop_after=k)
    run(world)
    assert world == clean_run(fresh_world())
```

## Round trip

Parsers and serializers: `parse(print(x)) == x` for every valid `x`, and `parse` rejects what `print` can never produce.

## Every state is legal

For stateful code, generate random sequences of actions and assert the invariants after each one: no two flags that must agree disagree, no state the domain forbids is reachable. When the state space is small and ordering is the risk, model it in TLA+ instead per [the formal guide](formal.md).
