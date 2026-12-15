module

public import Veil

/-! A graph case describes which outgoing edges each node sees on each of four
pushes. Valid cases need not expose their final SCCs on the first push. -/

@[expose] public section
namespace GraphCases

open Veil

abbrev NodeSet := OrdList String
abbrev Edge := String × String
abbrev Graph := OrdList Edge

structure Case where
  nodes : NodeSet
  full : Graph
  visible : List Graph

def deps (edges : Graph) (src : String) : NodeSet :=
  OrdList.ofList (edges.val.filterMap fun (a, b) => if a == src then some b else none)

-- Start from outgoing edges, not {src}: reachability here needs a nonempty path.
def reachable (nodes : NodeSet) (edges : Graph) (src : String) : NodeSet :=
  (List.range nodes.val.length).foldl (init := deps edges src) fun seen _ =>
    seen.val.foldl (fun acc n => TSet.union acc (deps edges n)) seen

def cycleNodes (nodes : NodeSet) (edges : Graph) : NodeSet :=
  TSet.filter nodes fun n => TSet.contains n (reachable nodes edges n)

def component (nodes : NodeSet) (edges : Graph) (src : String) : NodeSet :=
  TSet.filter (reachable nodes edges src) fun n => TSet.contains src (reachable nodes edges n)

def Case.initial (c : Case) : Graph := c.visible.headD OrdList.empty

def unionRows (rows : List Graph) : Graph := rows.foldl TSet.union OrdList.empty

def accepts (c : Case) : Bool :=
  let cyclic := cycleNodes c.nodes c.full
  c.visible.length == 4 &&
    c.full.val.all (fun (src, dst) => TSet.contains src c.nodes && TSet.contains dst c.nodes) &&
    unionRows c.visible == c.full &&
    !TSet.isEmpty cyclic &&
    cycleNodes c.nodes c.initial == cyclic &&
    -- Only cyclic nodes get another push from an iteration driver.
    (TSet.diff c.nodes cyclic).val.all (fun n => deps c.initial n == deps c.full n)

def lateMerge (c : Case) : Bool :=
  accepts c && c.nodes.val.any fun n =>
    component c.nodes c.initial n != component c.nodes c.full n

-- X's self-loop preserves cycle-node coverage before the two SCCs merge.
def first : Graph := OrdList.ofList [("A", "B"), ("B", "A"), ("X", "X"), ("X", "B")]
def late : Edge := ("A", "X")

def exampleCase : Case :=
  let full := TSet.insert late first
  { nodes := OrdList.ofList ["A", "B", "X"], full, visible := [first, full, first, first] }

-- The same bridge is visible only on A's fourth push.
def delayedCase : Case :=
  { exampleCase with visible := [first, first, first, exampleCase.full] }

-- Both valid fixtures start with A/B separate from X, then merge in the full graph.
#guard [exampleCase, delayedCase].all fun c =>
  accepts c &&
    component c.nodes c.initial "A" == OrdList.ofList ["A", "B"] &&
    component c.nodes c.full "A" == c.nodes

-- A noncyclic node cannot hide an outgoing edge on its first visit.
#guard
  let initial : Graph := OrdList.ofList [("B", "B")]
  let full := TSet.insert ("A", "B") initial
  let hidden : Case :=
    { nodes := OrdList.ofList ["A", "B"], full, visible := [initial, full, full, full] }
  !accepts hidden && accepts { hidden with visible := [full, full, full, full] }

end GraphCases
end

veil module GraphSampler

open GraphCases
set_option veil.deferVCGeneration true

def nodes : NodeSet := OrdList.ofList ["A", "B", "X"]
def edgeOrder : List Edge := nodes.val.flatMap fun src => nodes.val.map (src, ·)

def applyMask (rows : List Graph) (edge : Edge) (mask : Fin 16) : List Graph :=
  rows.zipIdx.map fun (row, i) => if mask.val.testBit i then TSet.insert edge row else row

def candidate (rows : List Graph) : Case :=
  { nodes, full := unionRows rows, visible := rows }

individual visible : List Graph
individual cursor : Nat

#gen_state

after_init {
  visible := List.replicate 4 OrdList.empty
  cursor := 0
}

-- One mask per edge: bit i exposes it in row i, and zero omits it altogether.
-- Storing the rows instead of the masks makes the sampled graph visible in the trace.
action sampleEdge (mask : Fin 16) {
  let i := cursor
  require h : i < edgeOrder.length
  visible := applyMask visible edgeOrder[i] mask
  cursor := i + 1
}

termination cursor = edgeOrder.length

-- Reachability probe, not a correctness condition: a violation is a valid late merge.
safety [noLateMergeWitness] ¬ (cursor = edgeOrder.length ∧ lateMerge (candidate visible))

#gen_spec

set_option veil.violationIsError false in
#simulate interpreted {} {} (seed := 0x614) (numTraces := 100) (maxSteps := 10)

end GraphSampler
