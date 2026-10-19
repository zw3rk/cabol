(program 1.1.0
(lam ctx_1
  (force
    (case
      [(builtin equalsInteger)
        [(builtin unIData) (con data (i 42))]
        (con integer 42)]
      (delay (error))
      (delay (con unit ()))))))