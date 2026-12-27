extends RefCounted

static var calls := 0

var count := 0
var stop := false
var seen: Array = []
var price: String = "five"
var discount: int = 1


func step() -> String:
	count += 1
	calls += 1
	return "misfit"


func loop() -> void:
	while not stop:
		seen.append("misfit")
		await Engine.get_main_loop().process_frame


func loop_thread() -> void:
	while not stop:
		seen.append("misfit")
		OS.delay_msec(10)
