(program 1.0.0
(lam ctx
  [(lam cons_bs_result_2
     (force
       [(force (builtin ifThenElse))
         [(lam eq_result_7
            (force
              [(force (builtin ifThenElse))
                eq_result_7
                (delay (con bool False))
                (delay (con bool True))]))
           [(builtin equalsByteString)
             cons_bs_result_2
             (con bytestring #41424344)]]
         (delay (error))
         (delay (con unit ()))]))
    [(builtin consByteString) (con integer 65) (con bytestring #424344)]]))