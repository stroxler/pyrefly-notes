
from __future__ import annotations

class Pair[T, U]:
    def __init__(self, a: T, b: U) -> None:
        self.a = a
        self.b = b

    def swapped(self) -> Pair[T, U]:
        return Pair[T, U](self.a, self.b)
