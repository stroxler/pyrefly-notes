
from typing import TypeVar

class A:
    pass

T = TypeVar("T", bound=A)

def create(cls: type[T]) -> T:
    return super(A, cls).__new__(cls)
