# Formal specifications

Executable models and model-checking experiments for Pyrefly development.
Each experiment belongs in its own subdirectory and should state its source
snapshot, assumptions, checked scope, and known limitations.

- [Historical cycle breaking](cycle-breaking/): a Quint model that searches
  ordered dependency graphs for entrypoint-dependent breakpoints.
- [Pyrefly SCC solving](pyrefly-scc/): original TLA+ models, a current-source
  audit, and reproducible coverage/deadlock probes.
- [Native Veil walkthroughs](veil/): interactive ports of the cycle-breaking,
  SCC re-entry, and graph-sampling experiments.
