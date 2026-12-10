# Why breaking each cycle at its lowest ID wasn't deterministic

Quint finds a counterexample on a **static, ordered, three-binding graph**:

```text
A → B → C
C → B      first dependency of C
C → A      second dependency of C
```

Both runs first break `B → C → B` at `B`. Starting at `A`, the next read from `C` hits the active `A` frame and breaks `A → B → C → A` at `A`. Starting at `B`, that read instead computes `A`, which reads the **existing placeholder for `B`**. The solver never makes a second breakpoint. The graph and dependency order are identical; only the entrypoint changes.

| Entrypoint | Bindings given placeholders | Placeholders that reached `C`'s toy answer |
| --- | --- | --- |
| `A` | `{A, B}` | `{A, B}` |
| `B` | `{B}` | `{B}` |

## Find it, then replay it

Run here with Quint **0.35.0** (`npx --yes @informalsystems/quint@0.35.0` also works). TLC needs Java.

```sh
# Exhaustive search. Expected failure: different final breakpoint sets.
quint verify CheckCycleBreaking.qnt --backend=tlc --invariant=entrypointInvariant

# Replay the three-binding witness without Java. Expected failure; save the trace.
quint run CheckCycleBreaking.qnt --backend=typescript --init=demoInit \
  --invariant=entrypointInvariant --seed=0x5cc --out-itf=demo.itf.json

# Check all cases finish and produce an answer for every node.
quint verify CheckCycleBreaking.qnt --backend=tlc --invariants withinScope completeAnswers
quint test CheckCycleBreaking.qnt --backend=typescript
```

The search generates all strongly connected graphs of two or three labeled bindings without self-edges, including both read orders wherever a binding has two dependencies. That's 53 ordered graphs and 157 unordered entrypoint pairs across them. All pairs finish within the model's 64-step cap; 12 pairs across six ordered graphs disagree. The single-cycle controls agree. Alloy isn't needed for this domain.

[Entrypoint counterexample trace](traces/entrypoint-counterexample.itf.json)

## A separate failure: a stack slice need not be a simple cycle

`steamInit` runs a six-binding sketch with two cycles sharing `S → P → Q`. From `M`, the read of `M` at the end of `M R S P Q A S P Q M` includes an earlier trip through `A`. The minimum of that slice is `A`, but the simple cycle `M R S P Q M` has minimum `M`. Run the replay command with `--init=steamInit --invariant=rawSliceIsSimple` to flag this. In this sketch, continuing the traversal eventually discovers `M` in both runs. Use the three-binding graph for the final-breakpoint counterexample and this one to show why a back-edge isn't necessarily a clean view of a cycle.

[Contaminated stack slice trace](traces/contaminated-slice.itf.json)

## What this models

The [February 2026 pre-fixpoint implementation](https://github.com/meta/pyrefly/blob/dec24cc8e11f7a37588261e0e574f74b76f7656d/pyrefly/lib/alt/answers_solver.rs#L209-L310) used a stack suffix to choose a minimum-ID breakpoint, allowed duplicate frames while reaching it, and reused placeholders and first-written answers. The model keeps those rules and one live component at a time, with explicit failure if that restriction or the step cap is exceeded. It fixes the dependency lists up front and runs each solve in isolation. It doesn't model how Python code generates the graph, shared-thread races, type solving, or diagnostics. Toy answers track only which placeholders flowed into a calculation; they aren't inferred Python types.
