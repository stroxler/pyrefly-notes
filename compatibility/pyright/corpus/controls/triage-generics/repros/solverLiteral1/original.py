
from typing import Literal

changes: dict[str, Literal["created", "removed"]] = {}
changes.update({name: "removed" for name in ["test.py"]})
