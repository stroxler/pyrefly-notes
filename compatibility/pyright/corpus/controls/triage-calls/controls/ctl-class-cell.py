from typing import assert_type
class C:
    def m(self) -> type:
        return __class__  # def-method control
    lam = lambda self: 1
assert_type(C().m(), type)
reveal_type(C.lam)
reveal_type(C().lam)
C().lam()  # bound-method control
