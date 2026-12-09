from collections import namedtuple
Dup = namedtuple("Dup", ["x", "x"])  # invalid without rename
Kw = namedtuple("Kw", ["x", "def"], rename=True)  # keyword renamed to _1
k = Kw(x=1, _1=2)
reveal_type(Kw)
