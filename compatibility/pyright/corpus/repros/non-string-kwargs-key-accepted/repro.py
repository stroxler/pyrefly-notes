from collections.abc import Callable

def call(f: Callable[..., int], kwargs: dict[int, int]) -> None:
    f(**kwargs)  # invalid even though the target signature is gradual
