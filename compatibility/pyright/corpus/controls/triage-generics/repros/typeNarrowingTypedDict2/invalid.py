
from typing import Literal, TypedDict

class Left(TypedDict):
    tag: Literal[1]
    value: int

class Right(TypedDict):
    tag: Literal[2]

def read(x: Left | Right, tag: Literal[1]) -> str:
    if x["tag"] is tag:
        return x["value"]
    return ""
