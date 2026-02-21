(program 1.0.0
(lam ctx
  (force
    [(force (builtin ifThenElse))
      [(builtin equalsInteger) (con integer 12345) (con integer 12345)]
      (delay (con unit ()))
      (delay (error))])))
