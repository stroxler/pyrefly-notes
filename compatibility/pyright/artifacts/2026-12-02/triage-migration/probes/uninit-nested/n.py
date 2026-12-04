class NestedFnInInit:
    x: int
    def __init__(self) -> None:
        def later() -> None:
            self.x = 3

class LambdaInInit:
    x: int
    def __init__(self) -> None:
        f = lambda: setattr(self, "y", 1)
        g = [self.x for _ in ()]

class NestedFnAssignOnly:
    x: int
    def __init__(self) -> None:
        def later() -> None:
            self.x = 3
        later()
