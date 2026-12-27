#lang racket/base
;; the reloadable part
(require reloadable)
(provide step! info new-price run run-by-name)

(struct cart (price discount) #:prefab)

(define count (make-persistent-state 'count (lambda () 0)))
(define kept (make-persistent-state 'kept (lambda () (cart 5))))
(define stop (make-persistent-state 'stop (lambda () #f)))
(define body (make-persistent-state 'body (lambda () '())))
(define calls (make-persistent-state 'calls (lambda () '())))
(define by-name (make-persistent-state 'by-name (lambda () '())))

;; a variable that was not declared persistent, to compare
(define plain-count 0)

(define (current-word) "new")

(define (step! outside)
  (set-box! outside (add1 (unbox outside)))
  (count (add1 (count)))
  (set! plain-count (add1 plain-count))
  (current-word))

(define (info what)
  (case what
    [(count) (count)]
    [(plain) plain-count]
    [(kept) (vector-ref (struct->vector (kept)) 1)]
    [(has-discount) (with-handlers ([exn:fail? (lambda (e) #f)])
                      (cart-discount (kept))
                      #t)]
    [(body) (body)]
    [(calls) (calls)]
    [(by-name) (by-name)]
    [(clear) (body '()) (calls '()) (by-name '())]
    [(stop) (stop #t)]))

(define (new-price) (cart-price (cart 5 1)))

(define (run)
  (let loop ()
    (unless (stop)
      (body (cons "new" (body)))
      (calls (cons (current-word) (calls)))
      (sleep 0.01)
      (loop))))

(define (run-by-name)
  (unless (stop)
    (by-name (cons "new" (by-name)))
    (sleep 0.01)
    (run-by-name)))
