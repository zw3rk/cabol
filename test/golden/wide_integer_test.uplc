(program 1.0.0
(lam ctx
  [(lam WS_PRODUCT
     [(lam WS_CHECK
        (force
          [(force (builtin ifThenElse))
            [(lam eq_result_13
               (force
                 [(force (builtin ifThenElse))
                   eq_result_13
                   (delay (con bool False))
                   (delay (con bool True))]))
              [(builtin equalsInteger)
                WS_CHECK
                (con integer 999999999999999999)]]
            (delay (error))
            (delay (con unit ()))]))
       [(builtin divideInteger) WS_PRODUCT (con integer 999999999999999999)]])
    [(builtin multiplyInteger)
      (con integer 999999999999999999)
      (con integer 999999999999999999)]]))