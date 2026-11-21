(program 1.1.0
(lam ctx_1
  (case
    [(builtin equalsInteger)
      [(builtin unIData) (con data (I 42))]
      (con integer 42)]
    (error)
    (con unit ()))))