(defmodule counter
  (behaviour gen_server)
  (export (start_link 0) (init 1) (handle_call 3) (handle_cast 2) (code_change 3)
          (new_cart 0) (price 1) (discount 1)))

(defrecord cart (price 5) (discount 1))
(defrecord state (count 0) cart)

(defun start_link ()
  (gen_server:start_link #(local demo_counter) 'counter '() '()))

(defun init (_args)
  (tuple 'ok (make-state cart (make-cart))))

(defun new_cart ()
  (make-cart))

(defun price (cart)
  (cart-price cart))

(defun discount (cart)
  (cart-discount cart))

(defun handle_call
  (('step _from (= (match-state count n cart c) s))
   (ets:update_counter 'elsewhere 'n 1)
   (tuple 'reply
          (tuple 'new (+ n 1) (element 2 c) (cart-discount c))
          (set-state-count s (+ n 1))))
  (('get_cart _from s)
   (tuple 'reply (state-cart s) s)))

(defun handle_cast (_message state)
  (tuple 'noreply state))

;; Up adds the field to the object in the state, down takes it away again.
(defun code_change
  ((_ (tuple 'state n (tuple 'cart p)) _)
   (tuple 'ok (make-state count n cart (make-cart price p))))
  (((tuple 'down _) (tuple 'state n (tuple 'cart p _)) _)
   (tuple 'ok (tuple 'state n (tuple 'cart p)))))
