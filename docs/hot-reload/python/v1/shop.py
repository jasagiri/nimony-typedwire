calls = 0  # a variable of the replaced file itself


class Cart:
    def __init__(self):
        self.price = 5


def step(state):
    global calls
    calls += 1
    state["count"] += 1
    return "old"


def loop(state, seen):
    while not state["stop"]:
        seen.append("old")
        state["wait"](0.01)
