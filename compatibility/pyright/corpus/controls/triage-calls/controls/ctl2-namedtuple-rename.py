from collections import namedtuple
Kw = namedtuple("Kw", ["x", "def"], rename=True)
reveal_type(Kw(x=1, _1=2))
Kw(x=1, _1=2, extra=3)  # invalid
Kw(x=1)                 # invalid: missing _1
Bad = namedtuple("Bad", ["x", "def"])  # invalid without rename
Dup2 = namedtuple("Dup2", "x x", rename=True)
reveal_type(Dup2._fields)
