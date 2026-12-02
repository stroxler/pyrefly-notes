def takes_int(a: int, b: int) -> None: ...

takes_int(
    1,
    "wrong",  # pyright: ignore
)

takes_int(
    1,
    "wrong",
)  # pyright: ignore

takes_int(  # pyright: ignore
    1,
    "wrong",
)
