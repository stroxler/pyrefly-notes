module

public import Demos.GraphCases
public meta import Demos.GraphCases

/-! A provisional answer can be read while refining a component, but the
caller must belong to that component. This model starts at the A/B cycle;
it does not model general DFS or multiple active components. -/

veil module Reentry

open GraphCases
set_option veil.deferVCGeneration true

param absorb : Bool
param publicationProbe : Bool

enum Stage = {laterPassStarts, leftComponent, readProvisional, unwound, refining, publication}

abbrev Answers := Std.ExtTreeMap String NodeSet

def initialMembers : NodeSet := OrdList.ofList ["A", "B"]

def answersFor (nodes : NodeSet) (answer : String → NodeSet) : Answers :=
  nodes.val.foldl (fun acc n => acc.insert n (answer n)) ∅

def emptyAnswers (nodes : NodeSet) : Answers := answersFor nodes fun _ => OrdList.empty

def visibleOnPush (node : String) (push : Nat) : NodeSet :=
  let rows := exampleCase.visible
  deps (rows[(push - 1) % rows.length]?.getD OrdList.empty) node

def readsStayInside (members : NodeSet) (reads : Graph) : Bool :=
  reads.val.all fun (caller, callee) => TSet.contains caller members && TSet.contains callee members

def refine (node : String) (previous : Answers) : NodeSet :=
  (deps exampleCase.full node).val.foldl
    (fun facts dep => TSet.union facts (previous.getD dep OrdList.empty)) (OrdList.ofList [node])

def reference : Answers := answersFor exampleCase.nodes fun n =>
  TSet.insert n (reachable exampleCase.nodes exampleCase.full n)

individual stage : Stage
individual members : NodeSet
individual stack : List String
individual restartPending : Bool
individual provisionalReads : Graph
individual previous : Answers
individual current : Answers
individual todo : NodeSet
individual published : Answers

#gen_state

after_init {
  stage := laterPassStarts
  members := initialMembers
  stack := ["A"]
  restartPending := false
  provisionalReads := OrdList.empty
  previous := answersFor initialMembers (fun _ => initialMembers)
  current := emptyAnswers initialMembers
  todo := OrdList.empty
  published := ∅
}

action descend {
  require stage = laterPassStarts
  require TSet.contains "X" (visibleOnPush "A" 2)
  stack := stack ++ ["X"]
  stage := leftComponent
}

-- X asks for B, an off-stack member. In the broken path the caller stays outside.
action reenter {
  require stage = leftComponent
  require TSet.contains "B" (visibleOnPush "X" 1)
  require TSet.contains "B" members
  require previous.contains "B"
  if absorb then
    let grown := TSet.union members (OrdList.ofList stack)
    restartPending := grown != members
    members := grown
  provisionalReads := TSet.insert ("X", "B") provisionalReads
  stage := readProvisional
  if absorb then
    assert readsStayInside members provisionalReads ∧ restartPending ∧ members == exampleCase.nodes
}

action unwind {
  require stage = readProvisional
  stack := []
  stage := unwound
  if absorb then
    assert stack = [] ∧ restartPending ∧ previous["B"]? == some initialMembers
}

action startCold {
  require stage = unwound ∧ restartPending
  stage := refining
  restartPending := false
  provisionalReads := OrdList.empty
  previous := emptyAnswers members
  current := emptyAnswers members
  todo := members
  assert previous == emptyAnswers exampleCase.nodes ∧ ¬ restartPending ∧ todo == exampleCase.nodes
}

-- After discovery, use full dependencies and a toy finite set-union lattice.
-- Every member reads the same previous snapshot, but pass order is unconstrained.
action driveOne {
  require stage = refining
  let node ← pick { n : String // n ∈ todo }
  current := current.insert node.val (refine node.val previous)
  todo := TSet.remove node.val todo
}

action finishPass {
  require stage = refining ∧ TSet.isEmpty todo
  if current == previous then
    published := current
    stage := publication
  else
    previous := current
    current := emptyAnswers members
    todo := members
}

-- Quint stutters here; leaving these states terminal preserves reachability.
termination stage = publication ∨ (stage = unwound ∧ ¬ absorb)

safety [noLeakage] readsStayInside members provisionalReads
safety [correctPublication]
  if stage = publication then
    published == reference ∧ members == exampleCase.nodes ∧ stack = [] ∧ ¬ restartPending
  else published.isEmpty

-- Only enabled for the walkthrough: a violation shows that publication was reached.
safety [publicationNotReached] publicationProbe → stage ≠ publication

#gen_spec

-- Expected solver bug: X reads B's provisional answer without having joined A/B.
set_option veil.violationIsError false in
#simulate interpreted { absorb := false, publicationProbe := false } {}
  (seed := 0x5cc) (numTraces := 1) (maxSteps := 24)

-- Exhaustive check of the fixed model, including every refinement order.
#model_check interpreted { absorb := true, publicationProbe := false } {} (sequential := true)

-- Expected reachability witness, not a solver bug.
set_option veil.violationIsError false in
#simulate interpreted { absorb := true, publicationProbe := true } {}
  (seed := 0x5cc) (numTraces := 1) (maxSteps := 24)

end Reentry
