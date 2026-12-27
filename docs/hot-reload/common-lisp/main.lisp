;;; One process for all questions. Each new version is compiled and loaded into
;;; the running image, which is what SLIME does with the forms that are sent to it.
;; Without this, SBCL takes the type that current-word returns from the file that
;; is compiled, and the running loop of v1 signals a type error when a later
;; version returns a string of another length. KEEP_DERIVED_TYPES=1 shows it.
(unless (sb-ext:posix-getenv "KEEP_DERIVED_TYPES")
  (proclaim '(notinline current-word)))

(defvar *count* 0)
(defvar *stop* nil)
(defvar *body* '())
(defvar *calls* '())
(defvar *by-name* '())

(defun source (version)
  (compile-file (format nil "~a/shop.lisp" version)
                :output-file (format nil "/tmp/~a.fasl" version)
                :verbose nil :print nil))

(load (source "v1"))

(defun say (key answer saw)
  (format t "~a~c~a~c~a~%" key #\Tab answer #\Tab saw)
  (finish-output))

(defmacro until (form what)
  `(let ((end (+ (get-universal-time) 20)))
     (loop until ,form
           do (when (> (get-universal-time) end)
                (format *error-output* "the new code did not arrive: ~a~%" ,what)
                (sb-ext:exit :code 1 :abort t))
              (sleep 0.05))))

(defun words (version)
  (cond ((string= version "v1") "old") ((string= version "v2") "new") (t version)))

(defun evaluate (version)
  (unless (sb-ext:posix-getenv "NO_SWAP")
    (load (source version)))
  (until (string= (step!) (words version)) version))

(format t "~a: ~a~%" (lisp-implementation-type) (lisp-implementation-version))

(defvar *cart* (make-instance 'cart :price 5))
(defvar *item* (make-item))
(sb-thread:make-thread #'run)
(sb-thread:make-thread #'run-by-name)
(until (and *body* *by-name*) "the loops")
(assert (string= (step!) "old"))

(let ((before *count*)
      (own-before *own*))
  (evaluate "v2")
  (let ((outside (and (> *count* before) (= (price *cart*) 5)))
        (own (> *own* own-before)))
    (say "keeps-state" (cond ((and outside own) "yes") (outside "partly") (t "no"))
         (format nil "the counter outside went on from ~d to ~d, the one that the replaced file declares with defvar from ~d to ~d, price ~d"
                 before *count* own-before *own* (price *cart*)))))

(let ((has (slot-exists-p *cart* 'discount)))
  (say "new-fields" (if (and has (eql (discount *cart*) 1)) "yes" "no")
       (if has
           (format nil "the CLOS object made before has the slot, with its initform ~d" (discount *cart*))
           "the object made before does not have the slot")))

(setf *body* '() *calls* '() *by-name* '())
(until (and (> (length *body*) 20) (> (length *by-name*) 20)) "a loop stopped")
(let ((inner (member "new" *body* :test #'string=))
      (by-name (member "new" *by-name* :test #'string=))
      (deep (spin 10000000)))
  (say "loop-moves-on" (cond ((and inner by-name) "yes") ((or inner by-name) "partly") (t "no"))
       (format nil "a loop form goes on with ~s (a function it calls says ~s); a notinline function that calls itself by name in tail position goes on with ~s, and 10000000 such calls ~a the stack"
               (remove-duplicates (copy-list *body*) :test #'string=)
               (remove-duplicates (copy-list *calls*) :test #'string=)
               (remove-duplicates (copy-list *by-name*) :test #'string=)
               (if (eq deep :done) "do not exhaust" "exhaust"))))

(flet ((try (version)
         (handler-case (progn (evaluate version) nil)
           (error (e) (substitute #\Space #\Newline (princ-to-string e))))))
  (let* ((struct (try "misfit-struct"))
         (struct-kept (and struct (string= (step!) "new") (eql (item-price *item*) 5)))
         (class (try "misfit")))
    (say "refuses-misfit"
         (cond ((and struct-kept class) "yes") ((or struct-kept class) "partly") (t "no"))
         (format nil "defstruct: ~a. defclass: ~a"
                 (if struct (format nil "refused, ~a" struct) "accepted")
                 (if class
                     (format nil "refused, ~a" class)
                     (format nil "accepted, the old object holds ~s in a slot now declared ~(~a~)"
                             (price *cart*)
                             (sb-mop:slot-definition-type
                              (find 'price (sb-mop:class-slots (find-class 'cart))
                                    :key #'sb-mop:slot-definition-name))))))))

(evaluate "v2")
(let ((before *count*))
  (evaluate "v1")
  (let ((ok (and (string= (step!) "old") (> *count* before))))
    (say "way-back" (if ok "partly" "no")
         (format nil "loading the source of the version before runs the old code again, the counter at ~d; the added slot and its value are dropped (~:[not there~;still there~])"
                 *count* (slot-exists-p *cart* 'discount)))))

(setf *stop* t)
(sb-ext:exit :code 0)
