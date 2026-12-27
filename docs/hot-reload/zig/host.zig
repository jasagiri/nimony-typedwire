//! The host of the library reload practice: it owns the state, loads a library and asks it
//! for its functions again after each load. Commands come on stdin.
const std = @import("std");

const State = extern struct { count: i32, cart: extern struct { price: i32 }, neighbor: i32 };
const Step = *const fn (*State, [*]u8, usize) callconv(.c) void;
const Loop = *const fn (*[*:0]const u8) callconv(.c) void;

extern fn dlopen(path: [*:0]const u8, mode: c_int) ?*anyopaque;
extern fn dlsym(handle: *anyopaque, name: [*:0]const u8) ?*anyopaque;
extern fn dlclose(handle: *anyopaque) c_int;
extern fn dlerror() ?[*:0]const u8;
extern fn printf(format: [*:0]const u8, ...) c_int;
extern fn fflush(stream: ?*anyopaque) c_int;
extern fn read(fd: c_int, buf: [*]u8, len: usize) isize;
extern fn usleep(usec: c_uint) c_int;

var state: State = .{ .count = 0, .cart = .{ .price = 5 }, .neighbor = 1234 };
var word: [*:0]const u8 = "";
var current: ?*anyopaque = null;
var previous: ?*anyopaque = null;
var step: Step = undefined;
var loop: Loop = undefined;

fn load(name: []const u8) !void {
    var path: [64]u8 = undefined;
    const z = try std.fmt.bufPrintSentinel(&path, "./lib{s}.so", .{name}, 0);
    const lib = dlopen(z, 2) orelse {
        _ = printf("%s\n", dlerror().?);
        return error.DlOpen;
    };
    previous = current;
    current = lib;
    step = @ptrCast(@alignCast(dlsym(lib, "step") orelse return error.NoStep));
    loop = @ptrCast(@alignCast(dlsym(lib, "loop") orelse return error.NoLoop));
}

pub fn main() !void {
    try load("v1");
    var line: [64]u8 = undefined;
    var out: [128]u8 = undefined;
    while (true) {
        // The test sends one line and waits for the answer.
        const n = read(0, &line, line.len);
        if (n <= 0) return;
        const command = std.mem.trimEnd(u8, line[0..@intCast(n)], "\n");
        if (std.mem.eql(u8, command, "step")) {
            step(&state, &out, out.len);
            _ = printf("%s\n", @as([*:0]u8, @ptrCast(&out)));
        } else if (std.mem.startsWith(u8, command, "load ")) {
            try load(command[5..]);
            _ = printf("loaded\n");
        } else if (std.mem.eql(u8, command, "close")) {
            _ = dlclose(previous.?);
            _ = usleep(200000);
            _ = printf("closed\n");
        } else if (std.mem.eql(u8, command, "start")) {
            const thread = try std.Thread.spawn(.{}, run, .{loop});
            thread.detach();
            _ = printf("started\n");
        } else if (std.mem.eql(u8, command, "loop")) {
            _ = usleep(200000);
            _ = printf("%s\n", @as(*volatile [*:0]const u8, &word).*);
        }
        _ = fflush(null);
    }
}

fn run(f: Loop) void {
    f(&word);
}
