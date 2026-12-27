(defmodule counter
  (behaviour gen_server)
  (export (start_link 0) (init 1) (handle_call 3) (handle_cast 2) (code_change 3)
          (new_cart 0) (price 1) (discount 1)))

(defrecord cart (price (tuple "5" "EUR")) (discount 1))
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
          (tuple 'misfit (+ n 1) (element 2 c) (cart-discount c))
          (set-state-count s (+ n 1))))
  (('get_cart _from s)
   (tuple 'reply (state-cart s) s)))

(defun handle_cast (_message state)
  (tuple 'noreply state))

(defun code_change (_vsn state _extra)
  (tuple 'ok state))
