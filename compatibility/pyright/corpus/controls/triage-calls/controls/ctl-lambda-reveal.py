f = lambda x, *rest, required: (x, rest, required)
reveal_type(f)
h = lambda *, k: k
reveal_type(h)
h(1)  # error: k is keyword-only
h(k=1)  # valid
