from typing import NotRequired, TypedDict

class D(TypedDict):
    maybe: NotRequired[str]

def read(d: D) -> str:
    return d["maybe"]
