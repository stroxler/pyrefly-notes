class InitOnlyA:
    def __init__(self) -> None:
        self.a = 1

class InitOnlyB:
    def __init__(self) -> None:
        self.b = 1

class BothInit(InitOnlyA, InitOnlyB):
    pass

class NewOnlyA:
    def __new__(cls) -> "NewOnlyA":
        return super().__new__(cls)

class NewOnlyB:
    def __new__(cls) -> "NewOnlyB":
        return super().__new__(cls)

class BothNew(NewOnlyA, NewOnlyB):
    pass

class MixedNewInit(NewOnlyA, InitOnlyB):
    pass

class NoCtorA: pass
class NoCtorB: pass

class BothNoCtor(NoCtorA, NoCtorB):
    pass
