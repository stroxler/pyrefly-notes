f = lambda x, *rest, required: (x, rest, required)
f(1, 2, required=3)  # valid
f(1, 2)  # error: missing keyword-only `required`
