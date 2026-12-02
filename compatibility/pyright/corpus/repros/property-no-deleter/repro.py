class C:
    @property
    def value(self) -> int:
        return 1

def bad(x: C) -> None:
    del x.value  # invalid: no deleter
