
def f() -> None:
    a: list[list[float]]
    b = a = [["bad"]]
    b[0].append(0.5)
