;;; -*- lexical-binding: t -*-
(require 'cl-lib)
(require 'eieio)

(cl-defstruct cart (price "5" :type string))

(defclass cart-object ()
  ((price :initarg :price :type string :initform "5")))

(defvar demo-count 0)

(defun demo-word () "misfit")

(defun demo-step ()
  (setq demo-count (1+ demo-count))
  (demo-word))

(defun demo-run ()
  (while (not demo-stop)
    (push "misfit" demo-body)
    (push (demo-word) demo-calls)
    (sleep-for 0.01)))
