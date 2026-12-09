import os
import sys
from typing import TYPE_CHECKING

def version_gated() -> None:
    if sys.version_info >= (4, 0):
        b = 1  # basedpyright: reportUnreachable

def platform_gated() -> None:
    e = OSError()
    if os.name == "nt":
        b = e.errno  # basedpyright: reportUnreachable

def after_return() -> None:
    return
    b = 1  # basedpyright: reportUnreachable

def noreturn_gated() -> None:
    sys.exit(1)
    b = 1  # basedpyright: reportUnreachable

if not TYPE_CHECKING:
    ...  # basedpyright: exempt (unreachable2.py expects no diagnostic)

if TYPE_CHECKING:
    ...
else:
    ...  # basedpyright: exempt
