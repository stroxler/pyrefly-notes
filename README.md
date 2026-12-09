# Docs for Pyrefly Development

These are design and planning docs for my own development flow - in particular
for agent-assisted development, which is often coordinated using markdown
files that I want to version control but not commit directly into the Pyrefly
codebase.

These are not user-facing docs, nor are they architecture docs intended to
have long lifetimes - they may prove useful for understanding architecture,
but they are each about a project and based on a snapshot in time; in addition
some projects will almost certainly not be implemented as described, or at all
(for example, I have multiple docs about different approaches to determinism
and at most one of them will be implemented on trunk).

## Formal specifications

Executable models, assumptions, audits, and reproduction instructions live under
[`formal-specs/`](formal-specs/). The first collection covers
[Pyrefly SCC solving](formal-specs/pyrefly-scc/).

## Compatibility audits

Dated [compatibility reports and reproduction kits](compatibility/) live beside
pinned corpora and result snapshots. The first audit covers
[Pyright and basedpyright](compatibility/pyright/).

## Archived projects

The existing project docs, design notes, and reproductions are archived under
[`old/`](old/), preserving their project directory structure. New project notes
can be added at the repository root.
