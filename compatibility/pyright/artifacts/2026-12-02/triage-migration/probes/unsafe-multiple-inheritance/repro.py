class InitOnlyA:
    def __init__(self) -> None: ...

class InitOnlyB:
    def __init__(self) -> None: ...

class BothInit(InitOnlyA, InitOnlyB):  # basedpyright: reportUnsafeMultipleInheritance
    pass


class NewOnlyA:
    def __new__(cls) -> "NewOnlyA": ...

class NewOnlyB:
    def __new__(cls) -> "NewOnlyB": ...

class BothNew(NewOnlyA, NewOnlyB):  # basedpyright: reportUnsafeMultipleInheritance
    pass


class MixedNewInit(NewOnlyA, InitOnlyB):  # basedpyright: reportUnsafeMultipleInheritance
    pass


class NoCtorA: ...
class NoCtorB: ...

class BothNoCtor(NoCtorA, NoCtorB):  # safe
    pass
