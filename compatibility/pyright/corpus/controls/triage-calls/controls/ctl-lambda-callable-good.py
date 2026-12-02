from collections.abc import Callable
ok: Callable[[int, int], int] = lambda x, y: x + y
bad: Callable[[int, int], int] = lambda x, *, y: x + y
bad(1, 2)  # runtime TypeError: y is keyword-only
