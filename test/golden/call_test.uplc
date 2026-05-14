(program 1.0.0
(lam ctx
  [(lam hash_result_2
     [(lam hash_result_4
        (force
          [(force (builtin ifThenElse))
            [(lam eq_result_8
               (force
                 [(force (builtin ifThenElse))
                   eq_result_8
                   (delay (con bool False))
                   (delay (con bool True))]))
              [(builtin equalsByteString) hash_result_2 hash_result_4]]
            (delay (error))
            (delay (con unit ()))]))
       [(builtin sha2_256) (con bytestring #68656c6c6f)]])
    [(builtin sha2_256) (con bytestring #68656c6c6f)]]))