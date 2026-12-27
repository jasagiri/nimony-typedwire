(defmodule loops
  (export (loop_local 1) (loop_qualified 1)))

(defun loop_local (to)
  (! to (tuple 'local 'new))
  (timer:sleep 10)
  (loop_local to))

(defun loop_qualified (to)
  (! to (tuple 'qualified 'new))
  (timer:sleep 10)
  (loops:loop_qualified to))
