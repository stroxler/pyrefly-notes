class C:
    lam = lambda self: 1
    def meth(self) -> int: return 1
    sup = lambda self: super()
c = C()
reveal_type(c.meth)
reveal_type(c.lam)
