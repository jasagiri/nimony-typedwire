# One process for all questions: the script of shop.gd gets the source of another version
# and is reloaded with Script.reload(true), which carries the state over.
extends SceneTree

var noswap := OS.has_environment("NOSWAP")
# a counter that lives outside the replaced script
var ticks := 0


func say(key: String, answer: String, saw: String) -> void:
	print(key, "\t", answer, "\t", saw)


func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("the new code did not arrive: ", what)
		OS.kill(OS.get_process_id())


func swap(shop: GDScript, version: String) -> int:
	if noswap:
		return OK
	shop.source_code = FileAccess.get_file_as_string("res://%s/shop.gd" % version)
	return shop.reload(true)


# an error in here ends only this function, which then returns null
func try_step(cart) -> Variant:
	return cart.call("step")


func _initialize() -> void:
	var shop: GDScript = load("res://shop.gd")
	var cart = shop.new()
	print("gdscript: Godot ", Engine.get_version_info().string)
	if OS.has_environment("THREAD"):
		# the loop in a thread, shown apart: see test.sh
		var thread := Thread.new()
		thread.start(cart.loop_thread)
		OS.delay_msec(100)
		print("thread: the loop runs in a thread, reloading the script")
		swap(shop, "v2")
		OS.delay_msec(300)
		print("thread: still running, step() returns ", cart.step())
		cart.stop = true
		thread.wait_to_finish()
		quit()
		return
	cart.loop()
	await create_timer(0.1).timeout
	for i in 3:
		check(cart.step() == "old", "start")
		ticks += 1

	var before: int = cart.count
	var err := swap(shop, "v2")
	check(cart.step() == "new", "v2 (error %d)" % err)
	ticks += 1
	var kept: bool = cart.count == before + 1 and shop.calls == before + 1 and ticks == before + 1 and cart.price == 5
	say("keeps-state", "yes" if kept else "no", "the counter of the object went on from %d to %d, the static variable of the replaced script is %d, the counter outside it %d, price %s"
			% [before, cart.count, shop.calls, ticks, cart.price])

	var fresh = shop.new()
	check(fresh.discount == 1, "a new object has the field")
	if "discount" in cart:
		say("new-fields", "yes", "the old object has the field, holding %s and not the 1 of the initializer, which a new object has" % cart.get("discount"))
	else:
		say("new-fields", "no", "the old object has no such field")

	cart.seen.clear()
	await create_timer(0.3).timeout
	var ran: bool = not cart.seen.is_empty()
	var words := {}
	for word in cart.seen.duplicate():
		words[word] = true
	if ran:
		say("loop-moves-on", "yes" if words.has("new") else "no", "a loop that waits for each frame goes on with %s" % ", ".join(words.keys()))
	else:
		say("loop-moves-on", "no", "a loop that waits for each frame runs no more after the reload, neither the old body nor the new one")

	before = cart.count
	err = swap(shop, "misfit")
	if err == OK:
		check(cart.step() == "misfit", "misfit")
		say("refuses-misfit", "no", "accepted: price is %s in the old object and %s in a new one" % [var_to_str(cart.price), var_to_str(shop.new().price)])
	else:
		say("refuses-misfit", "yes" if cart.step() == "new" else "no", "reload returns error %d" % err)

	before = cart.count
	swap(shop, "v1")
	var word: String = cart.step()
	if word == "old" and cart.count == before + 1:
		say("way-back", "partly", "no command for it: reloading the source of the first version runs the old code, the counter goes on from %d to %d, price is %s"
				% [before, cart.count, var_to_str(cart.price)])
	else:
		say("way-back", "no", "step() returns %s" % word)

	if not noswap:
		shop.source_code = "extends RefCounted\nfunc step( -> String:\n"
		err = shop.reload(true)
		print("broken: a source that does not parse: reload returns error %d" % err)
		print("broken: calling step() of the old object afterwards gives %s" % var_to_str(try_step(cart)))

	cart.stop = true
	quit()
