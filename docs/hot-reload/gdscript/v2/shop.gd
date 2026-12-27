extends RefCounted

static var calls := 0

var count := 0
var stop := false
var seen: Array = []
var price: int = 5
var discount: int = 1


func step() -> String:
	count += 1
	calls += 1
	return "new"


func loop() -> void:
	while not stop:
		seen.append("new")
		await Engine.get_main_loop().process_frame


func loop_thread() -> void:
	while not stop:
		seen.append("new")
		OS.delay_msec(10)
