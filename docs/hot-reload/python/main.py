"""One process for all questions. jurigged replaces the code when shop.py is saved."""
import importlib.metadata, shutil, sys, threading, time

shutil.copy("v1/shop.py", "shop.py")
import jurigged

jurigged.watch("./shop.py", logger=lambda event: None, poll=0.1)
import shop


def say(key, answer, saw):
    print(key, answer, saw, sep="\t", flush=True)


def until(condition, what):
    end = time.time() + 20
    while not condition():
        if time.time() > end:
            sys.exit(f"the new code did not arrive: {what}")
        time.sleep(0.05)


def save(version):
    """Saves another version and waits until a new call runs it."""
    shutil.copyfile(f"{version}/shop.py", "shop.py")
    word = {"v1": "old", "v2": "new"}.get(version, version)
    until(lambda: shop.step(state) == word, version)


print("python:", sys.version.split()[0])
print("jurigged:", importlib.metadata.version("jurigged"))
state = {"count": 0, "stop": False, "wait": time.sleep}
seen = []
cart = shop.Cart()
threading.Thread(target=shop.loop, args=(state, seen), daemon=True).start()
until(lambda: "old" in seen, "the loop")
assert shop.step(state) == "old"

before = state["count"], shop.calls
assert before[0] == before[1] > 0
save("v2")
kept = state["count"] > before[0] and cart.price == 5
own = shop.calls > before[1]
say("keeps-state", "yes" if kept and own else "partly" if kept else "no",
    f"the counter elsewhere went on from {before[0]} to {state['count']}, the one in the file from {before[1]} to {shop.calls}, price {cart.price}")

assert hasattr(shop.Cart(), "discount")
has = hasattr(cart, "discount")
say("new-fields", "yes" if has else "no",
    "the old object has the field" if has else "a new object has the field, the old one raises AttributeError")

del seen[:]
until(lambda: len(seen) > 20, "the loop stopped")
say("loop-moves-on", "yes" if "new" in seen else "no", f"the loop goes on with {sorted(set(seen))}")

save("misfit")
kinds = type(cart.price).__name__, type(shop.Cart().price).__name__
say("refuses-misfit", "no" if kinds[0] != kinds[1] else "yes",
    f"accepted: price is {kinds[0]} in the old object and {kinds[1]} in a new one")

save("v2")
recoder = jurigged.make_recoder(shop.step)
recoder.patch('def step(state):\n    state["count"] += 1\n    return "patched"\n')
assert shop.step(state) == "patched"
before = state["count"]
recoder.revert()
back = shop.step(state) == "new" and state["count"] == before + 1
say("way-back", "partly" if back else "no",
    "Recoder.revert undoes a patch made with Recoder.patch, not one from a saved file" if back else "revert changed nothing")
