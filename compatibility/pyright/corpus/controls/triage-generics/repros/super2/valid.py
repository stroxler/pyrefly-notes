from typing import TypeVar, assert_type
class A:
    pass
class Child(A):
    pass
T = TypeVar("T", bound=A)
def create(cls: type[T]) -> T:
    return super(A, cls).__new__(cls)
assert_type(create(Child), Child)
