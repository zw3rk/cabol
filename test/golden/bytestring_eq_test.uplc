(program 1.0.0
(lam ctx
  (force
    [(force (builtin ifThenElse))
      [(lam eq_result_4
         (force
           [(force (builtin ifThenElse))
             eq_result_4
             (delay (con bool False))
             (delay (con bool True))]))
        [(builtin equalsByteString)
          (con bytestring #616c696365)
          (con bytestring #616c696365)]]
      (delay (error))
      (delay
        (force
          [(force (builtin ifThenElse))
            [(builtin equalsByteString)
              (con bytestring #616c696365)
              (con bytestring #626f626279)]
            (delay (error))
            (delay (con unit ()))]))])))