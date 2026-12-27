(define-class <cart> ()
  (price #:init-value "5" #:getter price)
  #:metaclass <redefinable-class>)

;; a class that was not declared redefinable, to compare
(define-class <plain> ()
  (price #:init-value "5"))

(define (current-word) "misfit")

(define (step!)
  (set! *count* (+ *count* 1))
  (current-word))

;; the body is a named let: nothing can redefine it
(define (run)
  (let loop ()
    (unless *stop*
      (set! *body* (cons "misfit" *body*))
      (set! *calls* (cons (current-word) *calls*))
      (usleep 10000)
      (loop))))

;; the body is a procedure that calls itself by its name
(define (run-by-name)
  (unless *stop*
    (set! *by-name* (cons "misfit" *by-name*))
    (usleep 10000)
    (run-by-name)))
