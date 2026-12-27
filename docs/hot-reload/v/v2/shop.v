// v2 adds a field.
module main

import os
import time

struct Cart {
mut:
	price    int
	discount int
}

struct Shop {
mut:
	count int
	plain string // written by the loop
	// The object of the first version, with a neighbor right behind it. Last, so that a Cart of
	// another size moves nothing but the neighbor.
	cart     Cart
	neighbor int
}

__global calls = 0 // counted like Shop.count

@[live]
fn step(mut s Shop) string {
	s.count++
	calls++
	return '${s.count} new calls=${calls} price=${s.cart.price} discount=${s.cart.discount}'
}

@[live]
fn mark(mut s Shop) {
	s.plain = 'new'
}

// A loop that is not live; its body calls a live function.
fn outer_loop(mut s Shop) {
	for {
		mark(mut s)
		time.sleep(10 * time.millisecond)
	}
}

// A loop that is itself live.
@[live]
fn live_loop(mut s Shop) {
	for {
		s.plain = 'new-inside'
		time.sleep(10 * time.millisecond)
	}
}

fn main() {
	mut s := &Shop{
		cart:     Cart{
			price: 5
		}
		neighbor: 1234
	}
	for {
		match os.get_line() {
			'step' {
				println(step(mut s))
			}
			'start' {
				spawn outer_loop(mut s)
				println('started')
			}
			'start-live' {
				spawn live_loop(mut s)
				println('started')
			}
			'loop' {
				time.sleep(300 * time.millisecond)
				println(s.plain)
			}
			else {
				break
			}
		}
		flush_stdout()
	}
}
