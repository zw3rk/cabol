(program 1.0.0
(lam ctx
  [(lam ignore_25 (con unit ()))
    (force
      [(force (builtin ifThenElse))
        [(builtin lessThanInteger) (con integer 0) (con integer 2)]
        (delay (error))
        (delay (con unit ()))])]))
