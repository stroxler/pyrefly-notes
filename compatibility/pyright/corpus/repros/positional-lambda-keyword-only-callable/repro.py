from collections.abc import Callable

f: Callable[[int, int], int] = lambda x, *, y: x + y
