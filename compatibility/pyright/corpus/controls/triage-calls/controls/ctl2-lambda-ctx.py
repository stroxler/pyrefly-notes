from collections.abc import Callable
ok: Callable[[int, int], int] = lambda x, y: reveal_type(x)
f2: Callable[[int], int] = lambda x: reveal_type(x)
def take(cb: Callable[[int], int]) -> None: ...
take(lambda x: reveal_type(x))
