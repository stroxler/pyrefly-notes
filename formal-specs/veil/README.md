# Pyrefly experiments in Veil

Open this directory as the VS Code workspace with the Lean 4 extension and run
`lake build` once. Put the cursor on a `#simulate` or `#model_check` command to
see its result in Lean InfoView. The demos use the interpreter; they don't need
the separate Veil extension. Expected counterexamples are shown as information. The execution and
model-checking commands don't invoke an SMT solver.

- [CycleBreaking.lean](Demos/CycleBreaking.lean): start with the two runs on
  the same three-binding graph. Only their entrypoints differ. The full small
  search covers 53 ordered graphs and 157 entrypoint pairs; the controls and
  completion checks are separate. The final replay shows a different bug: a
  raw stack slice can include a detour. [Quint original](../cycle-breaking/).
- [Reentry.lean](Demos/Reentry.lean): see the provisional-answer leak, then
  check that absorbing the caller and restarting the component prevents it.
  The last simulation shows that the repaired run reaches publication.
- [GraphCases.lean](Demos/GraphCases.lean): the visibility fixtures and a
  separate sampled search for a late SCC merge. It does not drive the re-entry
  model over arbitrary graphs. [Quint originals](../pyrefly-scc/quintified/).

The publication and late-merge probes deliberately flag the state they want
Veil to show, so their counterexamples are witnesses, not bugs. The exhaustive
cycle-breaking and repaired re-entry runs match the Quint/TLC reachable-state
counts (2,027 and 37, respectively).

These models cover historical solver behavior and use provenance sets as toy
answers, not Python types. The larger [TLA+ model](../pyrefly-scc/behavior/)
is unchanged. To rerun one walkthrough directly:

```sh
lake env lean Demos/CycleBreaking.lean
```
