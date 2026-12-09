# Finding a provisional-answer leak in Pyrefly

When type calculations depend on one another in a cycle, Pyrefly solves them as a group—a strongly connected component (SCC). A calculation inside the group can use a provisional answer to break the cycle. A calculation outside the group must not see that answer as final.

The tricky case is a dependency path that **leaves the current component and then re-enters it**. If the solver treats the re-entry as an ordinary read, an intervening calculation can consume a provisional answer without joining the component. Pyrefly’s [April fix](https://github.com/meta/pyrefly/commit/7d09729fcf1c5d074277ded418822649d1ec4430) explicitly called this a violation of the specification. This Quint model recreates the shape of the bug; it is not the original production trace.

## Replay the bug and the fix

Run from this directory with Quint **0.35.0**. If Quint isn’t installed, replace `quint` below with `npx --yes @informalsystems/quint@0.35.0`.

```sh
quint run Reentry.qnt --backend=typescript --step=brokenStep \
  --invariant=noLeakage --seed=0x5cc
quint run Reentry.qnt --backend=typescript --observation=published \
  --max-steps=24 --seed=0x5cc
```

The first command is expected to fail at `noLeakage`. The second shows a run that reaches publication.

| Moment | What to look for |
| --- | --- |
| Leave the component | The solver has already found `A ↔ B`. A later visit reveals `A → X`, so the active stack becomes `[A, X]` while membership is still `{A, B}`. |
| Re-enter | `X` asks `B` for a provisional answer. The broken action leaves `X` outside the component. The fixed action absorbs it before the read and marks the pass for restart. |
| Unwind, then restart | The old answers remain available as the active work returns. The cold restart clears them and starts a fresh pass for all three members. |
| Publish | Each node’s toy answer contains all three nodes, as expected from reachability in the full graph. |

[Broken trace](traces/broken.itf.json) · [Fixed trace](traces/fixed.itf.json)

## Check more than one run

```sh
quint test Reentry.qnt --backend=typescript
quint verify Reentry.qnt --backend=tlc --invariants noLeakage correctPublication
```

The tests pin down the re-entry and restart transitions. The second command requires Java; it checks the two invariants across all 37 reachable states of this fixed sketch, varying the order in which members are driven. The publication trace separately shows that publication is reachable. The sketch starts mid-execution and uses full visibility and set union after restart to make the answer check concrete. It doesn’t model general discovery, nested driver handoff, or the determinism of Python types.

## Generate graph cases separately

[`GraphCases.qnt`](GraphCases.qnt) supplies the fixed case used above and can also sample other schedules. A case has one full dependency graph and four rows of visible edges. Each node advances through those rows on its own pushes. As in the Alloy generator, every edge must appear somewhere, the initial row must expose every cyclic node (not necessarily the final components), and every noncyclic node must see all its dependencies on its first push.

```sh
quint run GraphCases.qnt --main=GraphSampler --backend=typescript \
  --observation=lateMerge --max-steps=10 --seed=0x614
```

This finds a [sampled graph](traces/sampled-graph.itf.json) where the first row splits a component. The sampler doesn’t feed arbitrary cases into `Reentry.qnt`: the demo fixes one input and varies execution, rather than exploring the cross product of graphs and executions.

[Compare the delayed-edge case in the original and repaired TLA+ models](comparison/README.md) · [Smaller Quint examples motivated by Python](https://github.com/stroxler/learn-specification/tree/main/quint)
