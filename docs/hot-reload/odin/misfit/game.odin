// price was an i32; here it is an f32. The size of Game_Memory stays.
package game

import "core:c/libc"
import "core:strings"
import "core:thread"
import "core:time"

Cart :: struct {
	price: f32,
}

Game_Memory :: struct {
	count:    i32,
	cart:     Cart,
	neighbor: i32,
	loop:     cstring, // written by the loop
}

g: ^Game_Memory
calls: i32 // a global of the library, counted like g.count
quit: bool

// The exports the host of the template asks for.
@(export) game_init_window :: proc() {}
@(export) game_shutdown_window :: proc() {}
@(export) game_should_run :: proc() -> bool { return !quit }
@(export) game_shutdown :: proc() { free(g) }
@(export) game_memory :: proc() -> rawptr { return g }
@(export) game_memory_size :: proc() -> int { return size_of(Game_Memory) }
@(export) game_hot_reloaded :: proc(mem: rawptr) { g = (^Game_Memory)(mem) }
@(export) game_force_reload :: proc() -> bool { return false }
@(export) game_force_restart :: proc() -> bool { return false }

@(export)
game_init :: proc() {
	g = new(Game_Memory)
	g.cart.price = 5
	g.neighbor = 1234
}

// One command per update. The host looks for a new library after each update.
@(export)
game_update :: proc() {
	buf: [64]u8
	if libc.fgets(raw_data(buf[:]), len(buf), libc.stdin) == nil {
		quit = true
		return
	}
	switch strings.trim_space(string(cstring(raw_data(buf[:])))) {
	case "step":
		g.count += 1
		calls += 1
		libc.printf("%d misfit calls=%d price=%g\n", g.count, calls, f64(g.cart.price))
	case "start":
		thread.create_and_start(run, context)
		libc.printf("started\n")
	case "loop":
		time.sleep(200 * time.Millisecond)
		libc.printf("%s\n", g.loop)
	case "tick":
		libc.printf("ticked\n")
	}
	libc.fflush(libc.stdout)
}

// Never returns.
run :: proc() {
	for {
		g.loop = "misfit"
		time.sleep(10 * time.Millisecond)
	}
}
