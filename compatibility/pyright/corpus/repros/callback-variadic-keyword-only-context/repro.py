from typing import Protocol, assert_type

class Callback(Protocol):
    def __call__(self, *args: object, value: int) -> int: ...

f: Callback = lambda *args, value: assert_type(value, int)
