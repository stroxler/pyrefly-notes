class InitDirect:
    x: int
    def __init__(self) -> None:
        self.x = 3

class InitAug:
    x: int
    def __init__(self) -> None:
        self.x += 3

class HelperPlain:
    x: int
    def __init__(self) -> None:
        self.reset()
    def reset(self) -> None:
        self.x = 3

class HelperNotCalled:
    x: int
    def __init__(self) -> None:
        pass
    def never_called(self) -> None:
        self.x = 3

class AugInHelperCalled:
    x: int
    def __init__(self) -> None:
        self.bump()
    def bump(self) -> None:
        self.x += 3
