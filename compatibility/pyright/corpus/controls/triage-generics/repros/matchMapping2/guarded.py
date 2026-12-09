
from typing import TypedDict

class Empty(TypedDict):
    value: None
class Text(TypedDict):
    value: str

def f(x: Empty | Text, flag: bool) -> str:
    match x:
        case {"value": None} if flag:
            return ""
        case _:
            return x["value"]
