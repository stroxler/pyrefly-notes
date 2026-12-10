// Historical sketch: ordered dependency reads, a DFS stack that can contain
// duplicates, and the old minimum-of-the-raw-stack-slice rule.
module CycleBreaking {
  type Node = str
  type Graph = Node -> List[Node]
  type Holes = Set[Node]
  type Frame = { node: Node, nextDep: int, used: Holes }
  type Component = {
    anchor: int, end: int, members: Set[Node], replayed: Set[Node], planned: Set[Node],
  }
  type Event = { kind: str, node: Node, stack: List[Node], raw: List[Node], selected: Node }
  type Solve = {
    root: Node, frames: List[Frame], group: Component, placed: Holes,
    answers: Node -> Holes, event: Event, supported: bool,
  }

  pure val byId = List("A", "B", "C", "M", "P", "Q", "R", "S")
  pure def nodes(xs: List[Node]): Set[Node] = xs.foldl(Set(), (s, n) => s.union(Set(n)))
  pure def minimum(xs: Set[Node]): Node = byId.foldl("", (m, n) =>
    if (m == "" and xs.contains(n)) n else m)

  pure val noGroup: Component = { anchor: -1, end: -1, members: Set(), replayed: Set(), planned: Set() }
  pure def frame(n: Node): Frame = { node: n, nextDep: 0, used: Set() }
  pure def begin(root: Node): Solve = {
    root: root, frames: List(frame(root)), group: noGroup, placed: Set(), answers: Map(),
    event: { kind: "start", node: root, stack: List(root), raw: List(), selected: "" },
    supported: true,
  }
  pure def finished(s: Solve): bool = s.frames.length() == 0
  pure def stackOf(s: Solve): List[Node] = s.frames.foldl(List(), (xs, f) => xs.append(f.node))

  // Return a dependency's symbolic answer to the frame that requested it.
  pure def deliver(stack: List[Frame], answer: Holes): List[Frame] =
    if (stack.length() == 0) stack else {
      val i = stack.length() - 1
      val caller = stack[i]
      stack.slice(0, i).append({ ...caller, used: caller.used.union(answer) })
    }

  pure def onPop(c: Component, n: Node): Component =
    if (c.members.contains(n) and c.end > c.anchor) { ...c, end: c.end - 1 } else c

  // A returning frame never replaces the first completed answer for a binding.
  // Holes are just provenance tags: no Var pinning, type operations or diagnostics.
  pure def finishFrame(s: Solve, f: Frame): Solve = {
    val answer = if (s.answers.keys().contains(f.node)) s.answers.get(f.node) else f.used
    val group = if (s.frames.length() <= s.group.anchor + 1) noGroup else onPop(s.group, f.node)
    {
      ...s, frames: deliver(s.frames.slice(0, s.frames.length() - 1), answer), group: group,
      answers: s.answers.put(f.node, answer),
      event: { kind: "return", node: f.node, stack: stackOf(s), raw: List(), selected: "" },
    }
  }

  // The stack includes the requested binding while handling the read. The old
  // solver uses the *nearest* earlier copy to get the raw slice, but the *first*
  // occurrence to anchor the component. Those differ once a replay is active.
  pure def readBinding(s: Solve, n: Node): Solve = {
    val stack = stackOf(s).append(n)
    val top = stack.length() - 1
    val earlier = stack.indices().filter(i => i < top and stack[i] == n)
    val old = s.group
    val known = old.members.contains(n)
    val cached = s.answers.keys().contains(n)
    val hasHole = known and s.placed.contains(n)
    val atBreak = old.planned.contains(n) and not(cached or hasHole)
    val fresh = known and not(cached or hasHole or atBreak or old.replayed.contains(n))
    // A first replay of a known binding is normally allowed. Re-entering from
    // beyond the known stack segment absorbs the intervening frames and does not
    // get that exemption. This also lets a re-entry read an existing hole.
    val reentry = known and stack.length() >= old.end
    val absorbed = if (reentry) nodes(stack.slice(old.anchor, stack.length())).exclude(old.members) else Set()
    val extended: Component = {
      ...old, members: old.members.union(absorbed),
      replayed: old.replayed.union(absorbed).union(if (fresh) Set(n) else Set()),
      end: if (reentry) stack.length() else if (fresh) old.end + 1 else old.end,
    }
    val detect = not(cached or hasHole or atBreak or (fresh and not(reentry))) and earlier != Set()
    val nearest = earlier.fold(-1, (m, i) => if (i > m) i else m)
    val raw = if (detect) stack.slice(nearest, top) else List()
    val selected = if (detect) minimum(nodes(raw)) else ""
    val first = earlier.fold(top, (m, i) => if (i < m) i else m)
    // One live component is enough for these searches. Report a disjoint
    // component as outside the model, rather than merging it incorrectly.
    val supported = not(detect and old.anchor >= 0 and extended.end <= first)
    val group: Component = if (detect) {
      ...extended, anchor: if (old.anchor < 0 or first < old.anchor) first else old.anchor,
      end: stack.length(), members: extended.members.union(nodes(raw)),
      planned: extended.planned.union(Set(selected)),
    } else extended
    val placeHole = not(cached or hasHole) and group.planned.contains(n)
    val immediate = cached or hasHole or placeHole
    val answer = if (cached) s.answers.get(n) else Set(n)
    val kind = if (detect and placeHole) "detect+break" else if (detect) "detect"
      else if (placeHole) "break" else if (hasHole and not(cached)) "reuse hole"
      else if (cached) "reuse answer" else "descend"
    {
      ...s, supported: supported,
      group: if (immediate) onPop(group, n) else group,
      frames: if (immediate) deliver(s.frames, answer) else s.frames.append(frame(n)),
      placed: if (placeHole) s.placed.union(Set(n)) else s.placed,
      event: { kind: kind, node: n, stack: stack, raw: raw, selected: selected },
    }
  }

  pure def advance(g: Graph, s: Solve): Solve =
    if (finished(s) or not(s.supported)) s else {
      val i = s.frames.length() - 1
      val f = s.frames[i]
      val reads = g.get(f.node)
      if (f.nextDep == reads.length()) finishFrame(s, f) else {
        val caller = { ...f, nextDep: f.nextDep + 1 }
        readBinding({ ...s, frames: s.frames.slice(0, i).append(caller) }, reads[f.nextDep])
      }
    }

  pure def simpleRaw(s: Solve): bool = nodes(s.event.raw).size() == s.event.raw.length()
}
