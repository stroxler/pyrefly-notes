from typing import assert_type

class C:
    get_class = lambda self: __class__

assert_type(C().get_class(), type[C])
