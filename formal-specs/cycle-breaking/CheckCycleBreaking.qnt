module CheckCycleBreaking {
  import CycleBreaking.* from "./CycleBreaking"

  // Each outgoing list is ordered, fixed for the whole solve, and shared by
  // both runs. For three bindings without self-edges it has four possibilities.
  pure def orders(x: Node, y: Node): Set[List[Node]] =
    Set(List(x), List(y), List(x, y), List(y, x))
  pure val twoCycle: Graph = Map("A" -> List("B"), "B" -> List("A"))
  pure def reachable(g: Graph, src: Node): Set[Node] =
    1.to(g.keys().size()).fold(Set(src), (seen, _) =>
      seen.union(seen.map(n => nodes(g.get(n))).flatten()))
  pure def stronglyConnected(g: Graph): bool = g.keys().forall(n => reachable(g, n) == g.keys())
  pure val threeNodeGraphs: Set[Graph] =
    orders("B", "C").map(a => orders("A", "C").map(b => orders("A", "B").map(c =>
      Map("A" -> a, "B" -> b, "C" -> c))).flatten()).flatten().filter(stronglyConnected)
  pure val smallGraphs = threeNodeGraphs.union(Set(twoCycle))

  pure val demo: Graph = Map("A" -> List("B"), "B" -> List("C"), "C" -> List("B", "A"))
  pure val steamSketch: Graph = Map(
    "S" -> List("P"), "P" -> List("Q"), "Q" -> List("A", "M"),
    "A" -> List("S"), "M" -> List("R"), "R" -> List("S"),
  )
  pure val budget = 64
  type Scenario = { graph: Graph, l: Node, r: Node }
  type Comparison = { graph: Graph, left: Solve, right: Solve, ticks: int }
  var comparison: Comparison

  pure def rootPairs(g: Graph): Set[(Node, Node)] =
    g.keys().map(l => g.keys().filter(r => l != r and minimum(Set(l, r)) == l)
      .map(r => (l, r))).flatten()
  pure def scenarios(gs: Set[Graph]): Set[Scenario] = gs.map(g =>
    rootPairs(g).map(p => { graph: g, l: p._1, r: p._2 })).flatten()
  pure val inputs = scenarios(smallGraphs)
  pure val simpleCycleInputs = inputs.filter(c =>
    c.graph.keys().forall(n => c.graph.get(n).length() == 1))
  pure def start(c: Scenario): Comparison = {
    graph: c.graph, left: begin(c.l), right: begin(c.r), ticks: 0,
  }
  action init = {
    nondet c = inputs.oneOf()
    comparison' = start(c)
  }
  action simpleCycleInit = {
    nondet c = simpleCycleInputs.oneOf()
    comparison' = start(c)
  }
  action demoInit = comparison' = start({ graph: demo, l: "A", r: "B" })
  action steamInit = comparison' = start({ graph: steamSketch, l: "S", r: "M" })

  val graph = comparison.graph
  val left = comparison.left
  val right = comparison.right
  val finishedBoth = finished(left) and finished(right)
  action step = comparison' = if (finishedBoth or comparison.ticks == budget) comparison else {
    ...comparison, left: advance(graph, left), right: advance(graph, right), ticks: comparison.ticks + 1,
  }

  // The two runs have different entrypoints, not different input programs.
  val entrypointInvariant = not(finishedBoth) or left.placed == right.placed
  val toyAnswersAgree = not(finishedBoth) or left.answers == right.answers
  val rawSliceIsSimple = simpleRaw(left) and simpleRaw(right)
  val withinScope = left.supported and right.supported and (comparison.ticks < budget or finishedBoth)
  val completeAnswers = not(finishedBoth) or (left.answers.keys() == graph.keys() and right.answers.keys() == graph.keys())

  pure def solve(g: Graph, root: Node): Solve = 1.to(budget).fold(begin(root), (s, _) => advance(g, s))

  run singleCycleTest = all {
    solve(twoCycle, "A").placed == Set("A"),
    solve(twoCycle, "B").placed == Set("A"),
    solve(twoCycle, "A").answers == solve(twoCycle, "B").answers,
  }

  run overlapTest = {
    val fromA = solve(demo, "A")
    val fromB = solve(demo, "B")
    all {
      fromA.supported and fromB.supported and finished(fromA) and finished(fromB),
      fromA.placed == Set("A", "B"),
      fromB.placed == Set("B"),
      fromA.answers.get("C") == Set("A", "B"),
      fromB.answers.get("C") == Set("B"),
    }
  }

  // Check the whole finite input space even when TLC stops at the first witness.
  run exhaustiveSmallGraphsTest = {
    val completed = inputs.map(c => (c, solve(c.graph, c.l), solve(c.graph, c.r)))
    val mismatches = completed.filter(out => out._2.placed != out._3.placed)
    all {
      threeNodeGraphs.size() == 52,
      inputs.size() == 157,
      completed.forall(out => all {
        out._2.supported and out._3.supported and finished(out._2) and finished(out._3),
        out._2.answers.keys() == out._1.graph.keys(),
        out._3.answers.keys() == out._1.graph.keys(),
      }),
      mismatches.size() == 12,
      mismatches.map(out => out._1.graph).size() == 6,
      mismatches.forall(out => out._1.graph.keys().size() == 3),
    }
  }

  run contaminatedSliceTest = {
    // Look for the misleading selection in the trace, not just a repeated
    // binding anywhere in the stack. A belongs to the earlier detour.
    val saw = 1.to(budget).fold((begin("M"), false), (acc, _) => {
      val newer = advance(steamSketch, acc._1)
      (newer, acc._2 or (newer.event.node == "M" and newer.event.selected == "A" and not(simpleRaw(newer))))
    })
    all { saw._2, finished(saw._1), saw._1.placed == Set("A", "M") }
  }
}
