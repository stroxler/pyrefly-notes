# Pyright-family compatibility audit

This directory records Pyright and basedpyright questions relevant to migration to
Pyrefly. Start with [fixes and remaining issues](BUGS.md) for the outcomes and
public fixing commits. The dated [2026-12-02 report](report-2026-12-02.md)
holds the original analysis.

The audit has two layers: a systematic capture and soft replay of upstream Python
analysis roots, and a smaller set of deeply reviewed witnesses. Neither diagnostic
counts nor matching error locations are a compatibility score. Mypy-origin findings
are outside this audit; earlier mypy/ty comparisons are supporting historical notes.

## Contents

- `corpus/witnesses.jsonl` and `corpus/repros/`: 27 canonical self-contained witnesses,
  with the original Python target versions and migration settings. The 29 historical
  checks and two superseded variants remain in the dated artifacts.
- `corpus/controls/`: additional valid/invalid examples used in the detailed review.
- `artifacts/2026-12-02/`: pinned fixture archives, enumerations, captured effective
  configurations and upstream diagnostics, Pyrefly results, and reviewed findings.
- `scripts/run_witnesses.py`: small, standard-library-only witness replay.
- `scripts/run_upstream.py`: soft replay of captured upstream roots with translated
  configurations. It is **not** a replay of the TypeScript/Jest test assertions.

The compressed upstream manifest includes every captured invocation, including
configuration variants and inline Python roots. Source paths use
`{PYRIGHT_SOURCE}` and `{BASEDPYRIGHT_SOURCE}` placeholders. Other workspace paths
are normalized; these are evidence keys, not paths expected on your machine.

## Soft reproduction

Use Python 3.12 or newer for the scripts. The files being tested are never executed.
A development Pyrefly binary is needed to reproduce the recorded snapshot precisely.
The tested Rust/stub sources match public Pyrefly revision
`350102de8dce3082ed06546963fb9abc452df89d` (`1.6.0-dev.1`). For a source build:

```sh
git clone https://github.com/pyrefly-org/pyrefly.git
cd pyrefly
git checkout 350102de8dce3082ed06546963fb9abc452df89d
cargo build --release
```

From this notes repository, using that binary:

```sh
python3 compatibility/pyright/scripts/run_witnesses.py \
  --pyrefly /path/to/pyrefly/target/release/pyrefly --output /tmp/pyright-witnesses-new

python3 compatibility/pyright/scripts/run_witnesses.py \
  --pyrefly /path/to/pyrefly/target/release/pyrefly --output /tmp/pyright-migrated-new --migrated

python3 compatibility/pyright/scripts/run_upstream.py \
  --pyrefly /path/to/pyrefly/target/release/pyrefly --output /tmp/pyright-priority-new --priority
```

Drop `--priority` for the wider captured corpus. Use `--repo pyright` or
`--repo basedpyright` to select a source checker; `--case` accepts an exact invocation
ID. Source archives are extracted into the new output directory unless
`--source-root` supplies existing `pyright/` and `basedpyright/` trees.

Both scripts preserve old evidence by requiring a new output directory. A zero exit
means every selected check produced structured output, **not** that Pyrefly agreed
with the source checker. Nonzero output can reflect a timeout, an unsupported
non-Python fixture, migration failure, or replay error; examine the recorded status.
The per-case limit is 40 seconds and each Pyrefly check uses one thread.
`--migrated` checks diagnostic-setting translation at the recorded Python targets;
its CLI version override means it is not a test of `pythonVersion` migration.

## Reproduction boundaries

The upstream capture ran the real analysis helpers and kept their assertions intact.
The Pyrefly replay translates runtime configuration objects through `pyrefly init`.
This translation is approximate: rule aggregation, per-file directives, virtual
stdlib fixtures, callbacks, and checker-specific behavior need case-level review.
Inline Python sources are retained; replacing a virtual checker stdlib with the
archived full typeshed does not reproduce every fixture assumption.

The archives retain the upstream source notices and pinned test/stdlib snapshots.
No Pyrefly binary is committed here. The build hash and source/version provenance
are recorded in `artifacts/2026-12-02/versions.json`; a Cargo build need not be
byte-identical to the optimized binary used for this audit.

Keep later runs as new dated reports and artifact directories. This is a snapshot
and a small reproduction kit, not a permanent cross-checker conformance framework.
