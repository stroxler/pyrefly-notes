# Pyright-family fixes and decisions

**Read this page for the work queue.** The [dated audit](report-2026-12-02.md)
and its artifacts are supporting evidence, not a checklist you need to consume.
All unstarted findings below were reproduced at the audit's pinned build; they
are not claims about a later release. Existing issue status has not been checked.

## Initial fix batch

| Bug | Required outcome | Status |
|---|---|---|
| [Lambda parameter kinds](corpus/repros/lambda-keyword-only-after-varargs/repro.py) | Preserve positional-only and keyword-only kinds and parameter order; accept valid keyword-only calls and reject invalid calls/assignments. | Published for review; CI complete |
| [Namedtuple duplicate-field renaming](corpus/repros/namedtuple-rename/repro.py) | With `rename=True`, synthesize the duplicate's `_N` field consistently in construction and `_replace`; keep duplicate rejection without renaming. | Published for review; CI complete |

Both changes are implemented and independently reviewed, with a passing regression-test
commit before each implementation commit. The combined fixes pass 567 related
callable/contextual/namedtuple tests and 728 type/configuration tests. Before/after
checks on 27 historical witnesses show only the intended changes in these two families.
At the initial-batch update, both fixes were published for review and CI had
completed with no failed checks and non-blocking warnings; neither was merged.
The lambda diagnostic differential
contains seven signature-display replacements and eight removed unknown-type
errors, with no newly diagnosed errors after discounting the message replacements.
Public fixing-commit links can be added when the changes reach upstream.

## Localized pass — 2026-12-03

| Candidate | Outcome | State |
|---|---|---|
| `@no_type_check` annotations | Ignore signature annotations, including generic bounds/defaults, while still checking evaluated argument defaults. | Implemented and independently reviewed; published for review |
| Gradual-callable unpacking | Validate iterable/mapping shape and string keyword names without expanding argument-lint policy for `Any` calls. | Local verification and review complete; final CI running |
| `__iter__ = None` | Honor real class/metaclass slots, not instance-only attributes; preserve ordinary sequence fallback. | Local verification and review complete; final CI running |
| Bounded explicit `super` | Preserve the second argument's class, `Self`, or TypeVar identity in member/factory binding. | Local verification and review complete; final CI running |
| Multiline ignores | Honor comments on any line inside the diagnostic's own range. Do not widen diagnostics to force parity. | Local verification and review complete; final CI running |

Each behavior change has a passing test slice before its fix. The combined
stack passes 12,495 optimized tests, and the 27 historical witnesses replay with
exactly four intended changes. Final CI is still running; this is not a claim
that all fixes are merged or that the whole upstream suite is compatible.
Fixing-commit links will be recorded when the changes reach upstream. The
migration skill/checklist and real-project pilots remain deferred.

### Migration remedies for retained gaps

- **Implicit quoted recursive aliases:** the recognition gap remains. Adding
  canonical `TypeAlias` to an intentional alias preserves the RHS and is the
  verified mechanical remedy; do not automatically replace it with a `type`
  statement, which changes its runtime representation.
- **Closing-line ignores below a dict display:** Pyrefly and mypy report narrow
  per-entry diagnostics; Pyright and ty can report a whole-display diagnostic.
  A closing-brace comment may therefore be outside Pyrefly's error ranges. This
  is a granularity boundary, separate from the repaired own-range attachment bug.
  Port the intended suppression only after reviewing the individual errors.

## Constructor initialization follow-up — 2026-12-03

Implemented and independently reviewed in five focused test/plumbing/fix slices.
Ordinary class-local synchronous helpers are followed through top-level receiver calls,
with a visited set rather than a depth limit. Nested function definitions do not
count as initialization; eager class bodies and the existing `Final` policy are
preserved. Direct constructor writes and deletions retain their control-flow checks.
The stack passes 12,406 optimized tests. Review CI is pending; no merge is claimed.

## Larger or deferred bugs

- **Literal context in `dict.update` comprehensions.**
- **Reordered specialization of the current generic class's constructor.**
- **Quoted `TypeForm` call arguments.**
- **Structural `keys`/`__getitem__` keyword expansion.**
- **Class-body lambdas:** implicit `__class__` and instance-method binding are
  distinct witnesses; do not assume one repair fixes both.
- **Concrete tuple ordering:** preserve comparable literal cases. The separate
  tuple stress-test timeout remains an investigation, not a diagnosed regression.

Also retain narrower leads for chained-assignment context, positive TypedDict
literal-tag identity narrowing, unreachable-branch/exhausted-match coverage, and
`__new__` coverage in unsafe multiple inheritance. These should not expand the
initial fix stack.

## Known divergences and decisions to document

These are **not automatically bug-fix requirements**:

- **Properties:** class-side getter-vs-descriptor representation needs a support
  decision; permissive property deletion is explicitly mypy-aligned in current code.
- **Foreign ignore codes:** enabled `# pyright: ignore[...]` currently acts more
  broadly than Pyright's rule-specific suppression. Choose and document the contract.
- **Migration ignore bridge:** manual enabling is already documented; offering it
  from `init` is an adoption/automation decision.
- **Policy checks:** same-type redeclaration is hygiene vs type-conflict checking;
  configuration-inactive code is hinted rather than errored. Do not indiscriminately
  map `inactive-code` to `reportUnreachable`, including `TYPE_CHECKING` blocks.
- **Precision limits:** negative mapping-pattern narrowing and call-site return
  inference for plain untyped functions are separate support/performance decisions.

## Issue policy

Fix the selected small bugs directly. File substantial deferred bugs individually
when they need an owner or longer-term tracking, with one minimized repro and the
expected/actual behavior, after checking for duplicates. Use discussion issues for
unresolved support decisions; do not label an intentional divergence a defect.
The audit and structured findings hold the detailed evidence for each item.
