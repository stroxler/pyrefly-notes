# Same declared type repeated: basedpyright/pyright do not report reportRedeclaration.
a: int = 1
a: int = 2

def same_sig() -> int: ...
def same_sig() -> int: ...

class C:
    f: str
    f: str

# Different declared type: both report.
b: int = 1
b: str = "x"

def diff_sig() -> int: ...
def diff_sig() -> str: ...
