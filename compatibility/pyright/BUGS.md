# Pyright sweep: fixes and remaining issues

This is the short outcome of the Pyright and basedpyright test sweep. The
[dated report](report-2026-12-02.md) preserves the original analysis and links to the
replay data and controls.

## Fixed upstream

- [Preserve positional-only and keyword-only lambda parameters](https://github.com/pyrefly-org/pyrefly/commit/055dc1f1c9c336ff7de8c08d88c7e0176bd5d07a)
- [Rename duplicate `namedtuple` fields with `rename=True`](https://github.com/pyrefly-org/pyrefly/commit/37f64ebfdec3b1d60e3391f3c965201ccafc25e1)
- [Skip signature annotation checks under `@no_type_check`](https://github.com/pyrefly-org/pyrefly/commit/332549d900648a00c3dde017d19f9846e9f13a2a)
- [Validate unpacked arguments to gradual callables](https://github.com/pyrefly-org/pyrefly/commit/9c06fb0ae2befbb12f70932904ad6d715dd8566e)
- [Respect `__iter__ = None` instead of falling back to indexing](https://github.com/pyrefly-org/pyrefly/commit/bce6f1d1bd820fc0f4d8be00102f56ef12c2381f)
- Handle two-argument `super` with [bounded TypeVars](https://github.com/pyrefly-org/pyrefly/commit/d47c8734d4597d63b824ae31437b21b71a6f0d13) and [preserve receiver identity](https://github.com/pyrefly-org/pyrefly/commit/0a99ee9a3b1fab09546a9da62b5c2bcd8ccdfb33).
- [Honor multiline ignores within a diagnostic's own range](https://github.com/pyrefly-org/pyrefly/commit/9650843c9685fe60cb4aeaaa11329e632cb99129)
- Track constructor initialization through [class-local helper chains](https://github.com/pyrefly-org/pyrefly/commit/7ddd649d0155714e54f1d069943c99ec37e421d7) and [called local functions](https://github.com/pyrefly-org/pyrefly/commit/c1978ff9de4741514c629a6cbf2468215f9cd30b), without [crediting nested definitions alone](https://github.com/pyrefly-org/pyrefly/commit/762a30d7b1d1d543b15a7ba849d89dfef604d162).
- [Accept structural `keys()` / `__getitem__` objects in `**` unpacking](https://github.com/pyrefly-org/pyrefly/commit/f7b9e985048a0bec25c6ec274dc02b9f47aa7003)
- [Capture `__class__` in class-body lambdas](https://github.com/pyrefly-org/pyrefly/commit/29f4614063df5ec87a8f0fa0f5bcb55d50ed9aab)
- [Bind class-body lambdas as methods on instance access](https://github.com/pyrefly-org/pyrefly/commit/565e2642837039133b33607ce5b5dbd890d2b120)
- [Accept fixed-length tuple ordering when comparability is provable](https://github.com/pyrefly-org/pyrefly/commit/377d572849ed91cf6db7cf40e33aae42fdc2d109)
- [Keep literal context for dict comprehensions passed to `dict.update`](https://github.com/pyrefly-org/pyrefly/commit/f9b4abe60c30e5b828cf415bead6008e77a11a07)
- [Respect reordered type arguments in generic constructors](https://github.com/pyrefly-org/pyrefly/commit/b83b6d2551111181d4e85068b4fcdbd7d06a1720)

**Fix awaiting merge:** bound repeated type-alias expansion in the tuple
stress test (stack tip: `D137191099`; no upstream commit yet).

## Remaining issues

### Quoted `TypeForm[T]` call arguments

**Highest-priority bug to file.** Given `def identity[T](value: TypeForm[T]) -> TypeForm[T]`,
`identity("int | str")` should infer `TypeForm[int | str]`, just like
`identity(int | str)`. The sweep rejected the valid quoted call and lost its type
argument. Quoted expressions already work with a direct `TypeForm` annotation;
the gap is in function arguments. A fix should interpret the string in the
caller's scope when the parameter supplies `TypeForm` context, while still
rejecting invalid strings and leaving ordinary string arguments alone.
[Repro and invalid control](corpus/repros/quoted-typeform-pep747/repro.py).

### Lower-priority leads

- **[Chained assignment context](corpus/repros/chained-assignment-context/repro.py):** an annotated target can provide context to a single assignment, but the same nested list literal loses that context in a chain. Reference checkers differ on how much context should carry over to the other target.
- **[TypedDict tag identity narrowing](corpus/repros/typeddict-literal-identity-narrowing/repro.py):** `==` narrows the integer-literal tag; `is` does not. The lead is positive-branch precision, not excluding a variant after a failed identity comparison.
- **Unreachable-code coverage:** basedpyright also reports some narrowing-dead branches and exhausted `match` cases. Pyrefly's config-inactive hints are a different policy; mapping them wholesale would also affect cases like `TYPE_CHECKING` blocks.

### Migration and support boundaries

- **Quoted recursive aliases:** use explicit `TypeAlias` and keep the right-hand side. An automatic rewrite to `type` would change runtime representation. See the [migration guide](https://github.com/pyrefly-org/pyrefly/blob/aa47adf940a12c69b7109e211929501c44424f80/website/docs/migrate/pyright/source-rewrites.mdx).
- **Ignore comments:** enabling `# pyright: ignore` is a manual migration step, and Pyrefly does not match its rule list the way Pyright does. A closing-brace ignore can also miss Pyrefly's per-entry dict diagnostics even after multiline attachment is fixed.
- **Other differences:** class-side property access and deletion, same-type redeclaration, negative mapping-pattern narrowing, and return inference for untyped functions are support or policy decisions. The tuple-ordering fix is for operators; it does not change direct `.__lt__` signatures or cover the non-`bool` comparison in the stress case.
