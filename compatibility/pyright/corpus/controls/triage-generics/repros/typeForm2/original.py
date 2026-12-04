
from typing import assert_type
from typing_extensions import TypeForm

def identity[T](value: TypeForm[T]) -> TypeForm[T]:
    return value

assert_type(identity("int | str"), TypeForm[int | str])
identity("not a type expression")  # invalid control
