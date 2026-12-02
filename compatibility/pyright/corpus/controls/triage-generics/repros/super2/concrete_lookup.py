class A:
    pass
class Child(A):
    pass
def lookup(cls: type[Child]) -> None:
    super(A, cls)
