class Indexable:
    def __getitem__(self, index: int) -> int:
        return index

class NotIterable(Indexable):
    __iter__ = None

def bad(x: NotIterable) -> None:
    for _ in x:  # TypeError: explicit __iter__ = None blocks the fallback
        pass

def good(x: Indexable) -> None:
    for _ in x:
        pass
