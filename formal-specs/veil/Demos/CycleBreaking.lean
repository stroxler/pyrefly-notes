module

public import Veil
public import Demos.CycleSolver
public meta import Demos.CycleSolver

/-!
# Can the entrypoint change where we break a cycle?

Both runs get the same dependency lists and binding-ID order. Only the root
changes. Start with the replay of `A → B → C`, where `C` asks for `B` then `A`.
Both runs break at `B`; from `A`, the next read discovers another cycle, but
from `B` it just reuses `B`'s existing placeholder.

This is the February 2026 pre-fixpoint algorithm sketched in
`../cycle-breaking/`. Answers here are provenance sets, not Python types.
-/

open HistoricalCycles

public section

instance : Veil.Display Node where
  display n := .str n.label

-- Keep frame cursors and the replay bookkeeping out of the walkthrough trace.
instance : Veil.Display Solve where
  display s := Veil.ValueDisplay.recordJson "Solve" <|
    [("root", Veil.Display.display s.root),
     ("event", .str s.event.kind.label),
     ("binding", Veil.Display.display s.event.node),
     ("stack", Veil.Display.display s.event.stack)] ++
    (if s.event.raw.isEmpty then [] else [("raw slice", Veil.Display.display s.event.raw)]) ++
    (s.event.selected.toList.map fun n => ("selected", Veil.Display.display n)) ++
    [("breakpoints", Veil.Display.display s.placed)] ++
    (if s.finished then [("answers", Lean.Json.mkObj <| s.answers.map fun (n, used) =>
      (n.label, Veil.Display.display used))] else [])

veil module CycleBreaking

-- Run the ordinary Lean solver below directly, without generating its proof obligations.
set_option veil.deferVCGeneration true

param scenarios : List Scenario
param checkEntrypoint : Bool
param checkRawSlice : Bool

individual graph : Graph
individual fromLeft : Solve
individual fromRight : Solve
individual ticks : Nat

#gen_state

after_init {
  let index ← pick (Fin scenarios.length)
  let input := scenarios[index.val]
  graph := input.graph
  fromLeft := beginSolve input.leftRoot
  fromRight := beginSolve input.rightRoot
  ticks := 0
}

action advanceBoth {
  require ticks < budget ∧ ¬ (fromLeft.finished ∧ fromRight.finished)
  fromLeft := advance graph fromLeft
  fromRight := advance graph fromRight
  ticks := ticks + 1
}

safety [withinScope]
  fromLeft.supported ∧ fromRight.supported ∧ (ticks < budget ∨ (fromLeft.finished ∧ fromRight.finished))

safety [completeAnswers]
  fromLeft.finished ∧ fromRight.finished → fromLeft.complete graph ∧ fromRight.complete graph

safety [entrypointInvariant]
  checkEntrypoint ∧ fromLeft.finished ∧ fromRight.finished → fromLeft.placed = fromRight.placed

safety [rawSliceIsSimple]
  checkRawSlice → fromLeft.event.simpleRaw ∧ fromRight.event.simpleRaw

#gen_spec

-- The same static graph; only the entrypoint changes.
set_option veil.violationIsError false in
#simulate interpreted { scenarios := [overlapCase], checkEntrypoint := true, checkRawSlice := false } {}
  (numTraces := 1) (maxSteps := 64) (seed := 1)

-- Search all ordered graphs and entrypoint pairs for a counterexample.
set_option veil.violationIsError false in
#model_check interpreted { scenarios := smallCases, checkEntrypoint := true, checkRawSlice := false } {}
  (sequential := true)

-- Check completion and scope exhaustively, then check the single-cycle controls.
#model_check interpreted { scenarios := smallCases, checkEntrypoint := false, checkRawSlice := false } {}
  (sequential := true)
#model_check interpreted { scenarios := singleCycleCases, checkEntrypoint := true, checkRawSlice := false } {}
  (sequential := true)

-- Separate bug: the raw slice includes a detour through A and chooses A instead of M.
set_option veil.violationIsError false in
#simulate interpreted { scenarios := [steamCase], checkEntrypoint := false, checkRawSlice := true } {}
  (numTraces := 1) (maxSteps := 64) (seed := 1)

end CycleBreaking
