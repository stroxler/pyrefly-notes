from typing import reveal_type
def identity(x):
    return x
result = identity(1)
reveal_type(result)
