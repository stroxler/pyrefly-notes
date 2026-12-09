class C:
    @property
    def value(self) -> int: return 1
reveal_type(C.value)
def setit(x: C) -> None:
    x.value = 1  # invalid: no setter
class D:
    @property
    def v(self) -> int: return 1
    @v.deleter
    def v(self) -> None: ...
def delok(x: D) -> None:
    del x.v  # valid control
