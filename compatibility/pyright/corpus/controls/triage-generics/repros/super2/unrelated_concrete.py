class A:
    pass
class Unrelated:
    pass
def lookup(cls: type[Unrelated]) -> None:
    super(A, cls)
