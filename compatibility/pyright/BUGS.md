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
Both fixes are published for review. CI completed with no failed checks and
non-blocking warnings; neither change is merged. The lambda diagnostic differential
contains seven signature-display replacements and eight removed unknown-type
errors, with no newly diagnosed errors after discounting the message replacements.
Public fixing-commit links can be added when the changes reach upstream.

## Bugs to fix next

Start with these rather than opening an issue for every test difference:

- **`@no_type_check` annotations:** exempt the signature as well as the body.
- **Implicit quoted recursive aliases:** recognize `int | Sequence["Nested"]`;
  retain an unambiguously invalid non-member control.
- **Gradual-callable `**kwargs`:** validate string keyword names even when the
  callable's parameter list is gradual.
- **`__iter__ = None`:** do not fall back to `__getitem__` when iteration is
  explicitly disabled.
- **Multiline `# type: ignore`:** resolve the measured closing-line suppression
  mismatch, rather than classifying it as harmless diagnostic placement.
- **Bounded two-argument `super`:** accept `cls: type[T]` when the bound satisfies
  the class relationship; reject unrelated bounds.

## Larger or deferred bugs

- **Constructor helper initialization:** avoid the false positive on a direct
  one-depth `self.reset()` call, and do not credit a never-called nested function.
  This is the highest-impact deferred migration candidate, not a tiny mapping fix.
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
