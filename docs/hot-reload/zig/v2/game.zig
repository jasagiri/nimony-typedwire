// v2 adds a field.
const std = @import("std");

const Cart = extern struct { price: i32, discount: i32 };
/// Made by the host from the types of v1; every version gets a pointer to it.
const State = extern struct { count: i32, cart: Cart, neighbor: i32 };

/// A global of the library, counted like State.count.
var calls: i32 = 0;

export fn step(state: *State, out: [*]u8, len: usize) void {
    state.count += 1;
    calls += 1;
    _ = std.fmt.bufPrintSentinel(out[0..len], "{d} new calls={d} price={d} discount={d}", .{ state.count, calls, state.cart.price, state.cart.discount }, 0) catch unreachable;
}

extern fn usleep(usec: c_uint) c_int;

/// Never returns.
export fn loop(word: *[*:0]const u8) void {
    while (true) {
        @as(*volatile [*:0]const u8, word).* = "new";
        _ = usleep(10000);
    }
}
