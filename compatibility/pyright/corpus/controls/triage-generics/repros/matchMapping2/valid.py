
from typing import TypedDict

class Empty(TypedDict):
    value: None
class Text(TypedDict):
    value: str

def f(x: Empty | Text) -> str:
    match x:
        case {"value": None}:
            return ""
        case _:
            return x["value"]
