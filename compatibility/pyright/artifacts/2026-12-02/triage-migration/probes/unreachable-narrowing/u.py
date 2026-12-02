def narrowing_else(obj: str) -> list:
    if isinstance(obj, str):
        return []
    else:
        return obj          # 5: dead by narrowing

def narrowing_fallthrough(obj: str) -> list:
    if isinstance(obj, str):
        return []
    return obj              # 10: dead by narrowing

def exhaustive_match(value: int | str) -> None:
    match value:
        case int(): ...
        case str(): ...
        case _:
            ...             # 17: dead wildcard case

def redundant_case(value: int) -> None:
    match value:
        case int(): ...
        case str(): ...     # 22: impossible case

def unused_except() -> None:
    try:
        pass
    except ValueError:
        pass
    except ValueError:      # 29: duplicate except
        pass
