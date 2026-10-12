(program 1.1.0
(lam ctx_1
  [(lam u_5
     [(lam b_6
        (force
          [(force (builtin ifThenElse))
            b_6
            (delay (con unit ()))
            (delay (error))]))
       [(builtin equalsInteger) u_5 (con integer 42)]])
    [(builtin unIData) (con data (i 42))]]))