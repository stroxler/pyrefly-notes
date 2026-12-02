from collections.abc import KeysView

class KeywordSource:
    def keys(self) -> KeysView[str]:
        return {"x": 1}.keys()

    def __getitem__(self, key: str, /) -> int:
        return 1

def accept(**kwargs: int) -> None:
    pass

accept(**KeywordSource())
