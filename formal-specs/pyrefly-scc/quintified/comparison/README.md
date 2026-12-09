# The delayed edge in TLA+

In [`DelayedBridge.tla`](DelayedBridge.tla), `A` doesn't see `A → X` until its fourth push. All three nodes are cyclic in the first row, but they don't all belong to the same component yet. The input is legal under both the original and repaired graph contracts.

On the [pre-repair model](https://github.com/stroxler/pyrefly-notes/tree/e5e7ce781bdc458cbfa6b8cf294a9218bccd1b6b/formal-specs/pyrefly-scc), `CommittedSccMatchesTruth` fails when `{A, B}` **enters the final phase**, before publication. The failing trace does not show an actual bad publication. The [repaired model](https://github.com/stroxler/pyrefly-notes/pull/5) checks actual publication events and lets every member see a full visibility period after restart. The same fixture passes there.

To compare, run from `quintified/` inside a checkout of `pyrefly-notes`, with `TLC_JAR` set to an absolute path to `tla2tools.jar` and Java on `PATH`. This reads the two revisions into temporary directories; it doesn't change your checkout.

```sh
fixture="$PWD/comparison/DelayedBridge.tla"
spec=formal-specs/pyrefly-scc
root=$(git rev-parse --show-toplevel)
tmp=$(mktemp -d)

for rev in e5e7ce781bdc458cbfa6b8cf294a9218bccd1b6b be4919a6feed9d5464c35731c92518e87c3180d5; do
  mkdir "$tmp/$rev"
  git -C "$root" archive "$rev" "$spec" | tar -x -C "$tmp/$rev"
  python3 "$tmp/$rev/$spec/run_tlc.py" --jar "$TLC_JAR" --graph "$fixture"
done
```

The first run is expected to exit 12 with the named invariant violation. The second should exit 0. Neither run models Python type values.
