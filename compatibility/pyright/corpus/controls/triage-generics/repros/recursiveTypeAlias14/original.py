
from collections.abc import Sequence

Nested = int | Sequence["Nested"]

def accept(x: Nested) -> None:
    pass

accept([1, [2]])
accept(0.5)  # invalid
