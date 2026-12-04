from collections import namedtuple

Point = namedtuple("Point", "x, x", rename=True)
p = Point(x=1, _1=2)
p._replace(_1=3)
