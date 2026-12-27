;; One process for all questions. Each new version is loaded into the running
;; program, which evaluates its definitions as a REPL would.
(use-modules (oop goops) (ice-9 threads) (srfi srfi-1))

(define *count* 0)
(define *stop* #f)
(define *body* '())
(define *calls* '())
(define *by-name* '())

(load (string-append (getcwd) "/v1/shop.scm"))

(define (say key answer saw)
  (format #t "~a\t~a\t~a\n" key answer saw)
  (force-output))

(define (until pred what)
  (let ((end (+ (current-time) 20)))
    (let loop ()
      (unless (pred)
        (when (> (current-time) end)
          (format (current-error-port) "the new code did not arrive: ~a\n" what)
          (primitive-_exit 1))
        (usleep 50000)
        (loop)))))

(define words '(("v1" . "old") ("v2" . "new") ("misfit" . "misfit")))

(define (evaluate version)
  (unless (getenv "NO_SWAP")
    (load (string-append (getcwd) "/" version "/shop.scm")))
  (until (lambda () (string=? (step!) (assoc-ref words version))) version))

(format #t "guile: ~a\nchez: ~a\n" (version) (getenv "CHEZ_VERSION"))

(define cart (make <cart>))
(define plain (make <plain>))
(call-with-new-thread (lambda () (run)))
(call-with-new-thread (lambda () (run-by-name)))
(until (lambda () (and (pair? *body*) (pair? *by-name*))) "the loops")
(unless (string=? (step!) "old") (error "not the first version"))

(let ((before *count*))
  (evaluate "v2")
  (say "keeps-state"
       (if (and (> *count* before) (= (slot-ref cart 'price) 5)) "yes" "no")
       (format #f "the counter went on from ~a to ~a, price ~a" before *count* (slot-ref cart 'price))))

(let ((redefinable (slot-exists? cart 'discount))
      (ordinary (slot-exists? plain 'discount)))
  (say "new-fields"
       (cond ((and redefinable ordinary) "yes") ((or redefinable ordinary) "partly") (else "no"))
       (format #f "the object of the redefinable class ~a the slot, the one of an ordinary class ~a"
               (if redefinable "has" "does not have")
               (if ordinary "has it too" "does not"))))

(set! *body* '())
(set! *calls* '())
(set! *by-name* '())
(until (lambda () (and (> (length *body*) 20) (> (length *by-name*) 20))) "a loop stopped")
(let ((named-let (member "new" *body*))
      (by-name (member "new" *by-name*)))
  (say "loop-moves-on"
       (cond ((and named-let by-name) "yes") ((or named-let by-name) "partly") (else "no"))
       (format #f "a named let goes on with ~s (a procedure it calls says ~s), a procedure that calls itself by name goes on with ~s"
               (delete-duplicates *body*) (delete-duplicates *calls*) (delete-duplicates *by-name*))))

(evaluate "misfit")
(let* ((guile-accepts (number? (slot-ref cart 'price)))
       (chez (getenv "CHEZ"))
       (chez-refuses (string-prefix? "refused" chez)))
  (say "refuses-misfit"
       (cond ((and chez-refuses (not guile-accepts)) "yes") (chez-refuses "partly") (else "no"))
       (format #f "Guile: accepted, the old object holds ~s and a new one ~s. Chez, nongenerative record: ~a"
               (slot-ref cart 'price) (slot-ref (make <cart>) 'price) chez)))

(evaluate "v2")
(let ((before *count*))
  (evaluate "v1")
  (let ((ok (and (string=? (step!) "old") (> *count* before))))
    (say "way-back" (if ok "partly" "no")
         (format #f "loading the source of the version before runs the old code again, the counter at ~a; the added slot of the redefinable object is ~a"
                 *count* (if (slot-exists? cart 'discount) "still there" "dropped")))))

(set! *stop* #t)
(primitive-exit 0)
