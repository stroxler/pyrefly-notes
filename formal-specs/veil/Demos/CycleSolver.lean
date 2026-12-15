module

public import Lean

@[expose] public section

namespace HistoricalCycles

inductive Node where
  | a | b | c | m | p | q | r | s
  deriving BEq, DecidableEq, Hashable, Inhabited

def Node.label : Node → String
  | .a => "A" | .b => "B" | .c => "C" | .m => "M"
  | .p => "P" | .q => "Q" | .r => "R" | .s => "S"

instance : Repr Node where reprPrec n _ := n.label

-- This is the historical binding-ID order, not traversal order.
def byId : List Node := [.a, .b, .c, .m, .p, .q, .r, .s]

abbrev Nodes := List Node
abbrev Graph := List (Node × List Node)
abbrev Answers := List (Node × Nodes)

def nodeSet (xs : List Node) : Nodes := byId.filter xs.contains

def union (xs ys : Nodes) : Nodes := nodeSet (xs ++ ys)

def deps (graph : Graph) (n : Node) : List Node := (graph.lookup n).getD []

structure Frame where
  node : Node
  nextDep : Nat := 0
  used : Nodes := []
  deriving BEq, Hashable, Inhabited, Repr

structure Component where
  anchor : Option Nat := none
  stop : Nat := 0
  members : Nodes := []
  replayed : Nodes := []
  planned : Nodes := []
  deriving BEq, Hashable, Inhabited, Repr

inductive EventKind where
  | start | returning | detectAndBreak | detect | placeHole | reuseHole | reuseAnswer | descend
  deriving BEq, Hashable, Inhabited, Repr

def EventKind.label : EventKind → String
  | .start => "start" | .returning => "return" | .detectAndBreak => "detect+break"
  | .detect => "detect" | .placeHole => "break" | .reuseHole => "reuse hole"
  | .reuseAnswer => "reuse answer" | .descend => "descend"

structure Event where
  kind : EventKind
  node : Node
  stack : List Node
  raw : List Node := []
  selected : Option Node := none
  deriving BEq, Hashable, Inhabited, Repr

structure Solve where
  root : Node
  frames : List Frame
  group : Component := {}
  placed : Nodes := []
  answers : Answers := []
  event : Event
  supported : Bool := true
  deriving BEq, Hashable, Inhabited, Repr

def beginSolve (root : Node) : Solve :=
  { root, frames := [{ node := root }], event := { kind := .start, node := root, stack := [root] } }

def Solve.finished (s : Solve) : Bool := s.frames.isEmpty

def Solve.stack (s : Solve) : List Node := s.frames.map (·.node)

def deliver (frames : List Frame) (answer : Nodes) : List Frame :=
  match frames.getLast? with
  | none => []
  | some caller => frames.dropLast ++ [{ caller with used := union caller.used answer }]

def onPop (c : Component) (n : Node) : Component :=
  if c.members.contains n && c.stop > c.anchor.getD 0 then { c with stop := c.stop - 1 } else c

-- A duplicate frame never replaces the first completed answer for a binding.
def finishFrame (s : Solve) (f : Frame) : Solve :=
  let cached := s.answers.lookup f.node
  let answer := cached.getD f.used
  let group := if s.group.anchor.any (fun i => s.frames.length ≤ i + 1) then {}
               else onPop s.group f.node
  { s with
    frames := deliver s.frames.dropLast answer
    group
    answers := if cached.isSome then s.answers else (f.node, answer) :: s.answers
    event := { kind := .returning, node := f.node, stack := s.stack } }

-- Use the nearest earlier occurrence for the raw slice, but the first to
-- anchor the component. The two indices can differ during replay.
def readBinding (s : Solve) (n : Node) : Solve := Id.run do
  let stack := s.stack ++ [n]
  let earlier := s.stack.zipIdx.filterMap fun (node, i) => if node == n then some i else none
  let old := s.group
  let known := old.members.contains n
  let cached := s.answers.lookup n
  let hasHole := known && s.placed.contains n
  let atBreak := old.planned.contains n && !cached.isSome && !hasHole
  let fresh := known && !(cached.isSome || hasHole || atBreak || old.replayed.contains n)
  -- A replay may descend again. Re-entering from outside the known segment
  -- absorbs the intervening frames and does not get that exemption.
  let reentry := known && stack.length ≥ old.stop
  let absorbed := if reentry then (nodeSet (stack.drop (old.anchor.getD 0))).filter
    (fun x => !old.members.contains x) else []
  let extended : Component := { old with
    members := union old.members absorbed
    replayed := union old.replayed (absorbed ++ if fresh then [n] else [])
    stop := if reentry then stack.length else if fresh then old.stop + 1 else old.stop }
  let detect := !(cached.isSome || hasHole || atBreak || (fresh && !reentry)) && !earlier.isEmpty
  let first := earlier.headD s.frames.length
  let nearest := earlier.getLastD s.frames.length
  let raw := if detect then s.stack.drop nearest else []
  let selected := (nodeSet raw).head?
  -- A disjoint live component is outside the scope of this model.
  let supported := !(detect && old.anchor.isSome && extended.stop ≤ first)
  let group := if detect then { extended with
      anchor := some (min first (old.anchor.getD first))
      stop := stack.length
      members := union extended.members raw
      planned := union extended.planned selected.toList }
    else extended
  let placeHole := !cached.isSome && !hasHole && group.planned.contains n
  let immediate := cached.isSome || hasHole || placeHole
  let kind := if detect && placeHole then .detectAndBreak else if detect then .detect
    else if placeHole then .placeHole else if hasHole && !cached.isSome then .reuseHole
    else if cached.isSome then .reuseAnswer else .descend
  return { s with
    supported
    group := if immediate then onPop group n else group
    frames := if immediate then deliver s.frames (cached.getD [n]) else s.frames ++ [{ node := n }]
    placed := if placeHole then union s.placed [n] else s.placed
    event := { kind, node := n, stack, raw, selected } }

def advance (g : Graph) (s : Solve) : Solve :=
  if !s.supported then s else
    match s.frames.getLast? with
    | none => s
    | some f =>
      match (deps g f.node)[f.nextDep]? with
      | none => finishFrame s f
      | some n =>
        let caller := { f with nextDep := f.nextDep + 1 }
        readBinding { s with frames := s.frames.dropLast ++ [caller] } n

def Event.simpleRaw (e : Event) : Bool := (nodeSet e.raw).length == e.raw.length

def budget : Nat := 64

def run (g : Graph) (root : Node) : Solve :=
  (List.range budget).foldl (fun s _ => advance g s) (beginSolve root)

def Solve.complete (s : Solve) (g : Graph) : Bool :=
  nodeSet (s.answers.map Prod.fst) == nodeSet (g.map Prod.fst)

def orders (x y : Node) : List (List Node) := [[x], [y], [x, y], [y, x]]

def reachable (g : Graph) (src : Node) : Nodes :=
  (List.range g.length).foldl (fun seen _ => union seen (seen.flatMap (deps g))) [src]

def stronglyConnected (g : Graph) : Bool :=
  let ns := g.map Prod.fst
  ns.all fun n => reachable g n == nodeSet ns

def twoCycle : Graph := [(.a, [.b]), (.b, [.a])]

def threeNodeGraphs : List Graph :=
  ((orders .b .c).flatMap fun a => (orders .a .c).flatMap fun b =>
    (orders .a .b).map fun c => ([(.a, a), (.b, b), (.c, c)] : Graph)).filter stronglyConnected

def overlap : Graph := [(.a, [.b]), (.b, [.c]), (.c, [.b, .a])]

def steamSketch : Graph := [(.s, [.p]), (.p, [.q]), (.q, [.a, .m]),
                            (.a, [.s]), (.m, [.r]), (.r, [.s])]

structure Scenario where
  graph : Graph
  leftRoot : Node
  rightRoot : Node
  deriving BEq, DecidableEq, Hashable, Inhabited, Repr

def rootPairs (graph : Graph) : List Scenario := graph.flatMap fun (lhs, _) =>
  graph.filterMap fun (rhs, _) =>
    if lhs != rhs && (nodeSet [lhs, rhs]).head? == some lhs then some ⟨graph, lhs, rhs⟩ else none

def smallCases : List Scenario := (twoCycle :: threeNodeGraphs).flatMap rootPairs

def singleCycleCases : List Scenario := smallCases.filter fun c =>
  c.graph.all fun (_, ds) => ds.length == 1

def overlapCase : Scenario := ⟨overlap, .a, .b⟩
def steamCase : Scenario := ⟨steamSketch, .s, .m⟩

-- These small executable checks also pin the behavior outside Veil's traces.
#guard let l := run twoCycle .a; let r := run twoCycle .b
  l.placed == [.a] && r.placed == [.a] && (twoCycle.map Prod.fst).all
    (fun n => l.answers.lookup n == r.answers.lookup n)

#guard let l := run overlap .a; let r := run overlap .b
  l.placed == [.a, .b] && r.placed == [.b] &&
    l.answers.lookup .c == some [.a, .b] && r.answers.lookup .c == some [.b]

#guard let completed := smallCases.map fun c => (c, run c.graph c.leftRoot, run c.graph c.rightRoot)
  let mismatches := completed.filter fun (_, l, r) => l.placed != r.placed
  threeNodeGraphs.length == 52 && smallCases.length == 157 &&
    completed.all (fun (c, l, r) => l.supported && r.supported && l.finished && r.finished &&
      l.complete c.graph && r.complete c.graph) &&
    mismatches.length == 12 && ((mismatches.map fun (c, _, _) => c.graph).eraseDups).length == 6 &&
    mismatches.all (fun (c, _, _) => c.graph.length == 3)

#guard
  let result : Solve × Bool := (List.range budget).foldl (fun (s, seen) _ =>
    let next := advance steamSketch s
    (next, seen || (next.event.node == .m && next.event.selected == some .a && !next.event.simpleRaw)))
    (beginSolve .m, false)
  result.2 && result.1.finished && result.1.placed == [.a, .m]

end HistoricalCycles
