;;; main.el --- one Emacs for all questions -*- lexical-binding: t -*-
;; Each new version is evaluated in the running Emacs, as eval-buffer does.
;; The loop runs in a thread of its own.
(require 'cl-lib)

(defvar demo-stop nil)
(defvar demo-body nil)
(defvar demo-calls nil)

(defun source (version)
  (load (expand-file-name (concat version "/shop.el")) nil t t))

(source "v1")

(defun say (key answer saw)
  (princ (format "%s\t%s\t%s\n" key answer saw)))

(defun until (pred what)
  (let ((end (+ (float-time) 20)))
    (while (not (funcall pred))
      (when (> (float-time) end)
        (message "the new code did not arrive: %s" what)
        (kill-emacs 1))
      (sleep-for 0.05)
      (thread-yield))))

(defun evaluate (version)
  (unless (getenv "NO_SWAP")
    (source version))
  (let ((word (cond ((equal version "v1") "old") ((equal version "v2") "new") (t version))))
    (until (lambda () (equal (demo-step) word)) version)))

(princ (format "emacs: %s\n" emacs-version))

(defvar cart (make-cart))
(defvar object (make-instance 'cart-object))
(make-thread #'demo-run "loop")
(until (lambda () demo-body) "the loop")
(unless (equal (demo-step) "old") (error "not the first version"))

(let ((before demo-count))
  (evaluate "v2")
  (say "keeps-state"
       (if (and (> demo-count before) (= (cart-price cart) 5)) "yes" "no")
       (format "the counter (a defvar) went on from %d to %d, price %d" before demo-count (cart-price cart))))

(defun try (form)
  (condition-case err
      (format "%S" (funcall form))
    (error (format "error: %s" (car err)))))

(let ((struct (try (lambda () (cart-discount cart))))
      (object-slot (try (lambda () (slot-value object 'discount)))))
  (say "new-fields"
       (cond ((and (equal struct "1") (equal object-slot "1")) "yes")
             ((or (equal struct "1") (equal object-slot "1")) "partly")
             (t "no"))
       (format "reading the added field of the object made before: cl-defstruct %s, EIEIO %s" struct object-slot)))

(setq demo-body nil demo-calls nil)
(until (lambda () (> (length demo-body) 20)) "the loop stopped")
(say "loop-moves-on" (if (member "new" demo-body) "yes" "no")
     (format "the body of the running loop says %S; a function it calls by name says %S"
             (delete-dups (copy-sequence demo-body)) (delete-dups (copy-sequence demo-calls))))

(let ((refusal (condition-case err
                   (progn (evaluate "misfit") nil)
                 (error (error-message-string err)))))
  (if refusal
      (say "refuses-misfit" "yes" (format "refused: %s" refusal))
    (say "refuses-misfit" "no"
         (format "accepted: the old struct holds %S, a new one %S, and one made by a call that was expanded before the change %S"
                 (cart-price cart) (cart-price (funcall (intern "make-cart"))) (cart-price (make-cart))))))

(evaluate "v2")
(let ((before demo-count))
  (evaluate "v1")
  (let ((after-source (and (equal (demo-step) "old") (> demo-count before))))
    ;; unload-feature is the other way: it removes, it does not bring back
    (say "way-back" (if after-source "partly" "no")
         (format "evaluating the source of the version before runs the old code again, the counter at %d" demo-count))))

(setq demo-stop t)
(kill-emacs 0)
