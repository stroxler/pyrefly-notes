class NoGetItem:
    __iter__ = None
def a(x: NoGetItem) -> None:
    for _ in x:  # invalid: not iterable at all
        pass
class Indexable:
    def __getitem__(self, i: int) -> int: return i
class Dis(Indexable):
    __iter__ = None
def b(x: Dis) -> None:
    reveal_type(x.__iter__)
    iter(x)  # invalid
