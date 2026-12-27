(defclass cart ()
  ((price :initarg :price :type integer :reader price)
   (discount :initform 1 :reader discount)))

(defstruct item (price 5 :type integer))

;; a counter that this file itself starts at 0; defvar keeps the value there is
(defvar *own* 0)

(defun current-word () "new")

(defun step! ()
  (incf *count*)
  (incf *own*)
  (current-word))

(defun run ()
  (loop until *stop*
        do (push "new" *body*)
           (push (current-word) *calls*)
           (sleep 0.01)))

;; the body is a function that calls itself by its name, in tail position
(declaim (notinline run-by-name spin))
(defun run-by-name ()
  (unless *stop*
    (push "new" *by-name*)
    (sleep 0.01)
    (run-by-name)))

;; the same shape without the sleep, to see that the stack does not grow
(defun spin (n)
  (if (zerop n) :done (spin (1- n))))
