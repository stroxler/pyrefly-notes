from typing import assert_type
from typing_extensions import TypeForm
def identity[T](value: TypeForm[T]) -> TypeForm[T]:
    return value
identity("not a type expression")
