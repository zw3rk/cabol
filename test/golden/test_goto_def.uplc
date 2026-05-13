(program 1.0.0
(lam ctx
  (force
    [(force (builtin ifThenElse))
      [(builtin lessThanInteger) (con integer 0) (con integer 0)]
      (delay (con unit ()))
      (delay (con unit ()))])))