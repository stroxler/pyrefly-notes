def a(x: tuple[int], y: tuple[int]) -> bool: return x < y        # valid
def b(x: tuple[int], y: tuple[str]) -> bool: return x < y        # invalid at runtime
def c(x: tuple[int, int], y: tuple[int, int, int]) -> bool: return x < y  # valid
def d() -> bool: return (1,) < (2,)                              # valid literals
def e(x: tuple[int], y: tuple[float]) -> bool: return x < y      # valid
