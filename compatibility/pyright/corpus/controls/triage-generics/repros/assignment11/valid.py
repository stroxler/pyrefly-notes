
def f() -> None:
    a: list[list[float]]
    b = a = [[1]]
    b[0].append(0.5)
