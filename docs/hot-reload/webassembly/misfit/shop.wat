;; The module that is replaced, version misfit.
;; Memory, passed in by the host and shared: counter at 0, mark of the loop at 4, the object made by
;; "init" at 16, and another object right behind it at 20. A counter that the module starts itself,
;; once, at 12, with the mark that it did so at 8.
(module
  (import "env" "memory" (memory 1 1 shared))
  (import "env" "table" (table 6 funcref))
  ;; A counter of this instance, which the host does not hold.
  (global $own (mut i32) (i32.const 0))
  (elem (i32.const 0) $word $tick $own $price $discount $kept)
  ;; Every instance runs this. The mark keeps the counter from starting again.
  (func $start
    (if (i32.eqz (i32.load (i32.const 8)))
      (then
        (i32.store (i32.const 12) (i32.const 0))
        (i32.store (i32.const 8) (i32.const 1)))))
  (start $start)
  (func $kept (result i32) (i32.load (i32.const 12)))
  (func $word (result i32) (i32.const 3))
  (func $tick (result i32)
    (global.set $own (i32.add (global.get $own) (i32.const 1)))
    (i32.store (i32.const 12) (i32.add (i32.load (i32.const 12)) (i32.const 1)))
    (i32.store (i32.const 0) (i32.add (i32.load (i32.const 0)) (i32.const 1)))
    (i32.load (i32.const 0)))
  (func $own (result i32) (global.get $own))
  ;; The object is { price: f32, discount: i32 }.
  (func $price (result f32) (f32.load (i32.const 16)))
  (func $discount (result i32) (i32.load (i32.const 20)))
  (func (export "init")
    (i32.store (i32.const 16) (i32.const 5))
    (i32.store (i32.const 20) (i32.const 9)))
  ;; Never returns.
  (func (export "loop")
    (loop $again
      (i32.atomic.store (i32.const 4) (i32.const 3))
      (br $again))))
