class C:
    @property
    def value(self) -> int:
        return 1

p: property = C.value
