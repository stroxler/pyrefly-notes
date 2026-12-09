
from typing import Literal

changes: dict[str, Literal["created", "removed"]] = {}
changes.update({name: "bogus" for name in ["test.py"]})
