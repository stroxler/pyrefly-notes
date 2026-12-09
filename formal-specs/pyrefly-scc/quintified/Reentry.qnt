module Reentry {
  import GraphCases.* from "./GraphCases"

  type Answers = str -> Set[str]
  type Solver = {
    stage: str,
    members: Set[str],
    stack: List[str],
    restartPending: bool,
    provisionalReads: Graph,
    previous: Answers,
    current: Answers,
    todo: Set[str],
    published: Answers,
  }

  var s: Solver

  pure val nodes = example.nodes
  pure def emptyAnswers(ns: Set[str]): Answers = ns.mapBy(_ => Set())
  pure def visibleOnPush(node: str, pushCount: int): Set[str] =
    deps(example.visible[(pushCount - 1) % example.visible.length()], node)

  // Start just after discovering the A/B cycle. This demo models the
  // re-entry slice, not the general DFS or multi-component stack.
  action init = s' = {
    stage: "later pass starts",
    members: Set("A", "B"),
    stack: List("A"),
    restartPending: false,
    provisionalReads: Set(),
    previous: Set("A", "B").mapBy(_ => Set("A", "B")),
    current: emptyAnswers(Set("A", "B")),
    todo: Set(),
    published: Map(),
  }

  action descend = all {
    s.stage == "later pass starts",
    visibleOnPush("A", 2).contains("X"),
    s' = { ...s, stage: "left the component", stack: s.stack.append("X") },
  }

  // X asks for B, an off-stack member with a provisional answer.
  // In the old path the read could happen without absorbing the caller.
  action reenter(absorb) = all {
    s.stage == "left the component",
    visibleOnPush("X", 1).contains("B"),
    s.members.contains("B"),
    s.previous.keys().contains("B"),
    s' = {
      val grown = s.members.union(s.stack.foldl(Set(), (ns, n) => ns.union(Set(n))))
      { ...s,
        stage: "read a provisional answer",
        members: if (absorb) grown else s.members,
        restartPending: absorb and grown != s.members,
        provisionalReads: s.provisionalReads.union(Set(("X", "B"))),
      }
    },
  }

  action unwind = all {
    s.stage == "read a provisional answer",
    s' = { ...s, stage: "unwound", stack: List() },
  }

  action startCold = all {
    s.stage == "unwound",
    s.restartPending,
    s' = { ...s,
      stage: "refining",
      restartPending: false,
      provisionalReads: Set(),
      previous: emptyAnswers(s.members),
      current: emptyAnswers(s.members),
      todo: s.members,
    },
  }

  // Deliberate abstraction: AFTER discovery use full dependencies and a
  // finite set-union lattice, not Python types or push-driven visibility.
  // A pass reads its own previous snapshot; choose a fresh order each pass.
  action driveOne = {
    nondet n = s.todo.oneOf()
    val facts = deps(example.full, n).map(d => s.previous.get(d)).flatten()
    s' = { ...s,
      current: s.current.set(n, facts.union(Set(n))),
      todo: s.todo.exclude(Set(n)),
    }
  }

  action finishPass = if (s.current == s.previous)
    s' = { ...s, stage: "published", published: s.current }
  else
    s' = { ...s, previous: s.current, current: emptyAnswers(s.members), todo: s.members }

  action advance(absorb) =
    if (s.stage == "later pass starts") descend
    else if (s.stage == "left the component") reenter(absorb)
    else if (s.stage == "read a provisional answer") unwind
    else if (s.stage == "unwound" and s.restartPending) startCold
    else if (s.stage == "refining") {
      if (s.todo == Set()) finishPass else driveOne
    } else s' = s

  action step = advance(true)
  action brokenStep = advance(false)

  val noLeakage = s.provisionalReads.forall(read =>
    s.members.contains(read._1) and s.members.contains(read._2))

  pure val reference = nodes.mapBy(n => reachable(nodes, example.full, n).union(Set(n)))
  val published = s.stage == "published"
  val correctPublication = if (published)
    s.published == reference and s.members == nodes and s.stack == List() and not(s.restartPending)
    else s.published == Map()
  val coldRestart = s.stage == "refining" and s.previous == emptyAnswers(nodes)

  run missedAbsorptionTest = init.then(descend).then(reenter(false)).expect(not(noLeakage))

  run absorbAndRestartTest =
    init.then(descend).then(reenter(true))
      .expect(noLeakage and s.restartPending and s.members == nodes)
      .then(unwind)
      .expect(s.stack == List() and s.restartPending and s.previous.get("B") == Set("A", "B"))
      .then(startCold)
      .expect(coldRestart and not(s.restartPending) and s.todo == nodes)
}
