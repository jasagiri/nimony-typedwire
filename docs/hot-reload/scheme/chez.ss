;; Chez Scheme: a nongenerative record whose field gets another type.
(load "chez/v1.ss")
(define old (make-cart 5))
(define answer
  (guard (e (#t (with-output-to-string (lambda () (display "refused: ") (display-condition e)))))
    (unless (getenv "NO_SWAP") (load "chez/misfit.ss"))
    "accepted"))
(unless (equal? marker "misfit")
  (display "the new code did not arrive: chez misfit\n" (current-error-port))
  (exit 1))
(printf "~a; the old record still reads ~a\n" answer (cart-price old))
