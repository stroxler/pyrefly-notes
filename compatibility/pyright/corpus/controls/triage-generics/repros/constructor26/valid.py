
from __future__ import annotations

class Pair[T, U]:
    def __init__(self, a: T, b: U) -> None:
        self.a = a
        self.b = b

    def swapped(self) -> Pair[U, T]:
        return Pair[U, T](self.b, self.a)
