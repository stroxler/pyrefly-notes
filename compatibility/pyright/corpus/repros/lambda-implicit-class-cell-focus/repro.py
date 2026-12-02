from typing import assert_type

class C:
    get_class = staticmethod(lambda: __class__)

assert_type(C.get_class(), type[C])
