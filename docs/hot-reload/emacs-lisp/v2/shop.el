;;; -*- lexical-binding: t -*-
(require 'cl-lib)
(require 'eieio)

(cl-defstruct cart (price 5 :type integer)
  (discount 1))

(defclass cart-object ()
  ((price :initarg :price :type integer :initform 5)
   (discount :initform 1)))

(defvar demo-count 0)

(defun demo-word () "new")

(defun demo-step ()
  (setq demo-count (1+ demo-count))
  (demo-word))

(defun demo-run ()
  (while (not demo-stop)
    (push "new" demo-body)
    (push (demo-word) demo-calls)
    (sleep-for 0.01)))
