class Cart:
    def __init__(self):
        self.price = ["5", "EUR"]


def step(state):
    state["count"] += 1
    return "misfit"


def loop(state, seen):
    while not state["stop"]:
        seen.append("misfit")
        state["wait"](0.01)
