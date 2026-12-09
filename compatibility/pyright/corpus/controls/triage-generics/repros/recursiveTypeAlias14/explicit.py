from collections.abc import Sequence
from typing import TypeAlias
Nested: TypeAlias = int | Sequence["Nested"]
def accept(x: Nested) -> None:
    pass
accept([1, [2]])
accept(0.5)
