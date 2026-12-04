def right_kind() -> str:
    return 1  # type: ignore[bad-return]

def wrong_kind() -> str:
    return 1  # type: ignore[bad-assignment]

def mypy_code() -> str:
    return 1  # type: ignore[return-value]

def bare() -> str:
    return 1  # type: ignore
