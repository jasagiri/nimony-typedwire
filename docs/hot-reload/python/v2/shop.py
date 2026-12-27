class Cart:
    def __init__(self):
        self.price = 5
        self.discount = 1


def step(state):
    state["count"] += 1
    return "new"


def loop(state, seen):
    while not state["stop"]:
        seen.append("new")
        state["wait"](0.01)
