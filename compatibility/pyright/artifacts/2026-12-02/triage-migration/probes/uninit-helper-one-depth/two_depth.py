class C:
    x: int

    def __init__(self) -> None:
        self.outer()

    def outer(self) -> None:
        self.inner()

    def inner(self) -> None:
        self.x = 3
