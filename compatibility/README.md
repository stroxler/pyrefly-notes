# Compatibility audits

Each checker audit keeps a dated report beside the evidence needed to revisit it.
The reports are snapshots, not compatibility promises or checker rankings.

- [`pyright/`](pyright/): Pyright and basedpyright migration and type-checking behavior.
- Future mypy work can use the same layout when that audit starts.
- Future ty work should emphasize the meanings of library signatures and intentional
  semantic differences, rather than treating diagnostic equality as the goal.

A checker directory contains an entry README, `report-YYYY-MM-DD.md`, small
self-contained witnesses under `corpus/`, dated input/configuration/result
snapshots under `artifacts/YYYY-MM-DD/`, and a small rerun script when useful.

Reports distinguish enumerated inputs, attempted checks, structured results,
reviewed cases, configuration translations, intentional differences, and
confirmed bugs. A raw difference is a lead, not a bug count. Source revisions,
versions, exclusions, and validation limits belong beside every dated result.
