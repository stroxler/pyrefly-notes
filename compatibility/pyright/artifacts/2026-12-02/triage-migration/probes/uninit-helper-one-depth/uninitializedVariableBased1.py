from typing import final


class C:
    x: int  # should be reported as uninitialized

    def __init__(self) -> None:
        self.a_method_called_by_init()

        def foo() -> None:
            self.x = 3

    def a_method_not_called_by_init(self) -> None:
        self.x = 3

    def a_method_called_by_init(self) -> None:
        self.x += 3
