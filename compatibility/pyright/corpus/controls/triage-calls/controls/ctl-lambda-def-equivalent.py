def g(x, *rest, required): return (x, rest, required)
g(1, 2, required=3)  # valid
g(1, 2)  # error: missing keyword-only `required`
