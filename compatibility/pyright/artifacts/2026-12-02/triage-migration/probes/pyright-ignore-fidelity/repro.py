def right_tag() -> str:
    return 1  # pyright: ignore[reportReturnType]

def wrong_tag() -> str:
    return 1  # pyright: ignore[reportAssignmentType]

def nonexistent_tag() -> str:
    return 1  # pyright: ignore[reportNotARealRule]

def bare() -> str:
    return 1  # pyright: ignore

def pyrefly_kind_tag() -> str:
    return 1  # pyright: ignore[bad-return]

def unsuppressed() -> str:
    return 1
