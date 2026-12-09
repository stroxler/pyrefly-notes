module GraphCases {
  type Graph = Set[(str, str)]
  type Case = { nodes: Set[str], full: Graph, visible: List[Graph] }

  pure def deps(edges: Graph, src: str): Set[str] =
    edges.filter(e => e._1 == src).map(e => e._2)

  pure def reachable(nodes: Set[str], edges: Graph, src: str): Set[str] =
    1.to(nodes.size()).fold(deps(edges, src), (seen, _) =>
      seen.union(seen.map(n => deps(edges, n)).flatten()))

  pure def cycleNodes(nodes: Set[str], edges: Graph): Set[str] =
    nodes.filter(n => reachable(nodes, edges, n).contains(n))

  pure def component(nodes: Set[str], edges: Graph, src: str): Set[str] =
    reachable(nodes, edges, src).filter(n => reachable(nodes, edges, n).contains(src))

  // Same constraints as the Alloy graph generator for a fixed node set.
  // This does NOT assert that every execution discovers the full SCC in time.
  pure def accepts(c: Case): bool = if (c.visible.length() != 4) false else {
    val cyclic = cycleNodes(c.nodes, c.full)
    val initial = c.visible[0]
    all {
      c.full.forall(e => c.nodes.contains(e._1) and c.nodes.contains(e._2)),
      c.visible.foldl(Set(), (edges, row) => edges.union(row)) == c.full,
      cyclic != Set(),
      cycleNodes(c.nodes, initial) == cyclic,
      // With no iteration driver, a noncyclic node only gets its first row.
      c.nodes.exclude(cyclic).forall(n => deps(initial, n) == deps(c.full, n)),
    }
  }

  // Simulation fixture: A -> X is hidden on A's first push; X -> B
  // is already visible on X's first push. X's self-loop means the
  // cycle-node coverage rule holds even before the components merge.
  pure val first = Set(("A", "B"), ("B", "A"), ("X", "X"), ("X", "B"))
  pure val late = ("A", "X")
  pure val example: Case = {
    nodes: Set("A", "B", "X"),
    full: first.union(Set(late)),
    visible: List(first, first.union(Set(late)), first, first),
  }

  // Same full graph and initial partition, but A sees the bridge only
  // on its fourth push. The fixture is valid under the Alloy assumptions.
  pure val delayed: Case = { ...example,
    visible: List(first, first, first, first.union(Set(late))),
  }

  run lateMergeFixturesTest = all {
    accepts(example),
    accepts(delayed),
    component(example.nodes, example.visible[0], "A") == Set("A", "B"),
    component(example.nodes, example.full, "A") == example.nodes,
  }

  run noncyclicFirstVisitTest = {
    val initial = Set(("B", "B"))
    val full = initial.union(Set(("A", "B")))
    val hidden: Case = {
      nodes: Set("A", "B"), full: full, visible: List(initial, full, full, full),
    }
    all {
      not(accepts(hidden)),
      accepts({ ...hidden, visible: List(full, full, full, full) }),
    }
  }
}

module GraphSampler {
  import GraphCases.*

  pure val nodes = Set("A", "B", "X")
  pure val edges = List(("A", "A"), ("A", "B"), ("A", "X"),
                        ("B", "A"), ("B", "B"), ("B", "X"),
                        ("X", "A"), ("X", "B"), ("X", "X"))
  pure val rows = Set(0, 1, 2, 3)
  type Masks = (str, str) -> Set[int]

  var masks: Masks
  var cursor: int

  action init = all {
    masks' = edges.foldl(Map(), (m, e) => m.put(e, Set())),
    cursor' = 0,
  }

  // A mask per edge, not one nondeterministic choice over all graph cases.
  // Empty mask = absent from the full graph. Coverage holds by construction.
  action step = if (cursor == edges.length()) all {
    masks' = masks,
    cursor' = cursor,
  } else {
    nondet mask = rows.powerset().oneOf()
    all {
      masks' = masks.set(edges[cursor], mask),
      cursor' = cursor + 1,
    }
  }

  val candidate: Case = {
    val snapshots = List(0, 1, 2, 3).foldl(List(), (acc, i) =>
      acc.append(masks.keys().filter(e => masks.get(e).contains(i))))
    { nodes: nodes,
      full: masks.keys().filter(e => masks.get(e) != Set()),
      visible: snapshots }
  }
  val accepted = cursor == edges.length() and accepts(candidate)

  val lateMerge = if (accepted)
    candidate.nodes.exists(n =>
      component(candidate.nodes, candidate.full, n) !=
      component(candidate.nodes, candidate.visible[0], n))
    else false
}
