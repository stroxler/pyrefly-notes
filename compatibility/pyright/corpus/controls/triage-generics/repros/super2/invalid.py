from typing import TypeVar
class A:
    pass
class Unrelated:
    pass
U = TypeVar("U", bound=Unrelated)
def create(cls: type[U]) -> U:
    return super(A, cls).__new__(cls)
