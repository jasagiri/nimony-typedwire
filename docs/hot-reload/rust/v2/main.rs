// v2 adds a field.
use std::io::Write;
use std::sync::atomic::{AtomicU32, AtomicU8, Ordering::SeqCst};
use std::{thread, time::Duration};

#[repr(C)]
struct Cart {
    price: i32,
    discount: i32,
}
/// The object of the first version, with a neighbor right behind it.
#[repr(C)]
struct Shop {
    cart: Cart,
    neighbor: i32,
}
/// State on the heap, made once by main.
struct Shared {
    count: AtomicU32,
    plain: AtomicU8,
    boundary: AtomicU8,
    inside: AtomicU8,
    inner: AtomicU8,
    bare: AtomicU8,
}

/// The same count as Shared::count, in a global, to see whether globals are kept.
static GLOBAL: AtomicU32 = AtomicU32::new(0);
const WORDS: [&str; 4] = ["", "old", "new", "misfit"];
const WORD: u8 = 2;

fn tick(shop: &mut Shop, shared: &Shared) {
    let count = shared.count.fetch_add(1, SeqCst) + 1;
    let global = GLOBAL.fetch_add(1, SeqCst) + 1;
    let out = std::fs::OpenOptions::new().append(true).create(true).open("/tmp/out");
    writeln!(
        out.expect("open /tmp/out"),
        "{count} {} global={global} price={} discount={} plain={} boundary={} inside={} inner={} bare={}",
        WORDS[WORD as usize],
        shop.cart.price,
        shop.cart.discount,
        WORDS[shared.plain.load(SeqCst) as usize],
        WORDS[shared.boundary.load(SeqCst) as usize],
        WORDS[shared.inside.load(SeqCst) as usize],
        WORDS[shared.inner.load(SeqCst) as usize],
        WORDS[shared.bare.load(SeqCst) as usize],
    )
    .expect("write /tmp/out");
}

/// A loop that is not told of a change.
fn plain_loop(shared: &Shared) {
    loop {
        shared.plain.store(WORD, SeqCst);
        thread::sleep(Duration::from_millis(10));
    }
}

fn mark(shared: &Shared) {
    shared.boundary.store(WORD, SeqCst);
}

/// The same loop, with its body behind a call boundary.
fn boundary_loop(shared: &'static Shared) {
    loop {
        subsecond::HotFn::current(mark).call((shared,));
        thread::sleep(Duration::from_millis(10));
    }
}

fn inner(shared: &Shared) {
    shared.inner.store(WORD, SeqCst);
}

/// A loop that is as a whole behind a call boundary, and calls through HotFn in every round.
fn inside_loop(shared: &Shared) {
    loop {
        shared.inside.store(WORD, SeqCst);
        subsecond::HotFn::current(inner).call((shared,));
        thread::sleep(Duration::from_millis(10));
    }
}

/// The same without a call inside.
fn bare_loop(shared: &Shared) {
    loop {
        shared.bare.store(WORD, SeqCst);
        thread::sleep(Duration::from_millis(10));
    }
}

fn main() {
    dioxus_devtools::connect_subsecond();
    let shop = Box::leak(Box::new(Shop {
        cart: Cart { price: 5, discount: 0 },
        neighbor: 1234,
    }));
    let shared: &'static Shared = Box::leak(Box::new(Shared {
        count: AtomicU32::new(0),
        plain: AtomicU8::new(0),
        boundary: AtomicU8::new(0),
        inside: AtomicU8::new(0),
        inner: AtomicU8::new(0),
        bare: AtomicU8::new(0),
    }));
    // subsecond::call catches the unwinding of a stale call and runs its closure again.
    thread::spawn(move || subsecond::call(|| subsecond::HotFn::current(inside_loop).call((shared,))));
    thread::spawn(move || subsecond::call(|| subsecond::HotFn::current(bare_loop).call((shared,))));
    thread::spawn(move || plain_loop(shared));
    thread::spawn(move || boundary_loop(shared));
    loop {
        // Not `call(|| tick(shop, shared))`: subsecond 0.7.10 takes a closure the size of a pointer
        // for a function pointer and never patches it, so the function and its arguments go apart.
        subsecond::HotFn::current(tick).call((&mut *shop, shared));
        thread::sleep(Duration::from_millis(200));
    }
}
