def takes_int(a: int, b: int) -> None: ...

takes_int(
    1,
    "wrong",  # type: ignore
)

takes_int(
    1,
    "wrong",
)  # type: ignore

takes_int(  # type: ignore
    1,
    "wrong",
)
