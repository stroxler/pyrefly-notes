from typing import assert_type
class A:
    pass
class Child(A):
    pass
def create(cls: type[Child]) -> Child:
    return super(A, cls).__new__(cls)
assert_type(create(Child), Child)
