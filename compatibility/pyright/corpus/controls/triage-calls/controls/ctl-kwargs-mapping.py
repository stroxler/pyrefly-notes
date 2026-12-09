from collections.abc import Mapping
class M(Mapping[str, int]):
    def __getitem__(self, k: str) -> int: return 1
    def __iter__(self): ...
    def __len__(self) -> int: return 0
def accept(**kwargs: int) -> None: ...
accept(**M())  # valid control
accept(**{"x": 1})  # valid control
