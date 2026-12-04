def t(**kw: int) -> None: ...
def call(kwargs: dict[int, int]) -> None:
    t(**kwargs)  # invalid: non-string keys
def call2(kwargs: dict[str, int]) -> None:
    t(**kwargs)  # valid
