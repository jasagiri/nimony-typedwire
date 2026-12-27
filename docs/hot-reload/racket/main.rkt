#lang racket/base
;; The permanent part. One process for all questions: each new version is saved
;; over live/shop.rkt and reloadable loads it into the running program.
(require reloadable racket/list)

(set-reload-poll-interval! #f)

(define (entry name)
  (reloadable-entry-point->procedure (make-reloadable-entry-point name "live/shop.rkt")))
;; a counter that lives here, outside the file that is replaced
(define outside (box 0))
(define step-in (entry 'step!))
(define (step!) (step-in outside))
(define info (entry 'info))
(define new-price (entry 'new-price))
(define run (make-reloadable-entry-point 'run "live/shop.rkt"))
(define run-by-name (make-reloadable-entry-point 'run-by-name "live/shop.rkt"))
(void (reload!))

(define (say key answer saw)
  (printf "~a\t~a\t~a\n" key answer saw)
  (flush-output))

(define (until pred what)
  (define end (+ (current-seconds) 20))
  (let loop ()
    (unless (pred)
      (when (> (current-seconds) end)
        (eprintf "the new code did not arrive: ~a\n" what)
        (exit 1))
      (sleep 0.05)
      (loop))))

(define (word version)
  (case version [("v1") "old"] [("v2") "new"] [else version]))

(define (save version)
  (unless (getenv "NO_SWAP")
    ;; dynamic-rerequire goes by the time of the file, in seconds
    (sleep 1.1)
    (copy-file (build-path version "shop.rkt") "live/shop.rkt" #t)
    (file-or-directory-modify-seconds "live/shop.rkt" (current-seconds))
    (reload!))
  (until (lambda () (equal? (step!) (word version))) version))

(printf "racket: ~a\n" (version))
(printf "reloadable: commit 2c2320ae3f38\n")

(void (thread (reloadable-entry-point-value run)))
(void (thread (reloadable-entry-point-value run-by-name)))
(until (lambda () (and (pair? (info 'body)) (pair? (info 'by-name)))) "the loops")
(unless (equal? (step!) "old") (error "not the first version"))

(for ([i 3]) (step!))
(define before (info 'count))
(define plain-before (info 'plain))
(define outside-before (unbox outside))
(save "v2")
(let ([persisted (and (> (info 'count) before) (= (info 'kept) 5))]
      [elsewhere (> (unbox outside) outside-before)]
      [plain (> (info 'plain) plain-before)])
  (say "keeps-state" (cond [(and persisted elsewhere) "yes"] [elsewhere "partly"] [else "no"])
       (format "declared with make-persistent-state in the replaced file, the counter went on from ~a to ~a (price ~a), and one outside from ~a to ~a; a plain variable of the replaced file ~a, from ~a to ~a"
               before (info 'count) (info 'kept) outside-before (unbox outside)
               (if plain "went on too" "started over") plain-before (info 'plain))))

(let ([has (info 'has-discount)])
  (say "new-fields" (if has "yes" "no")
       (if has
           "the struct made before has the field"
           "the struct made before is not one of the new struct type, its accessor raises an error")))

(void (info 'clear))
(until (lambda () (and (> (length (info 'body)) 20) (> (length (info 'by-name)) 20))) "a loop stopped")
(let ([inner (member "new" (info 'body))]
      [by-name (member "new" (info 'by-name))])
  (say "loop-moves-on" (cond [(and inner by-name) "yes"] [(or inner by-name) "partly"] [else "no"])
       (format "a named let goes on with ~s (a procedure it calls says ~s), a procedure that calls itself by name goes on with ~s"
               (remove-duplicates (info 'body)) (remove-duplicates (info 'calls))
               (remove-duplicates (info 'by-name)))))

(let ([refusal (with-handlers ([exn:fail? exn-message])
                 (save "misfit")
                 #f)])
  (if refusal
      (say "refuses-misfit" "yes" (format "refused: ~a" refusal))
      (say "refuses-misfit" "no"
           (format "accepted: the kept struct holds ~s and a new one ~s" (info 'kept) (new-price)))))

(save "v2")
(define here (info 'count))
(save "v1")
(let ([ok (and (equal? (step!) "old") (> (info 'count) here))])
  (say "way-back" (if ok "partly" "no")
       (format "saving the source of the version before loads the old code again, the persistent counter at ~a" (info 'count))))

(void (info 'stop))
(exit 0)
