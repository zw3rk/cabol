(program 1.1.0
(lam ctx_1
  (force
    [(force (builtin ifThenElse))
      [(builtin equalsInteger)
        [(builtin unIData) (con data (i 42))]
        (con integer 42)]
      (delay (con unit ()))
      (delay (error))])))