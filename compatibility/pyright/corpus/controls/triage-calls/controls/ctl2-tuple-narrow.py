from enum import Enum
class E(Enum):
    A = 1
    B = 2
def f(x: tuple[E], y: tuple[E]) -> bool: return x < y
def g(a: int, b: int) -> bool:
    if a == 1 and b == 2:
        return (a,) < (b,)
    return False
