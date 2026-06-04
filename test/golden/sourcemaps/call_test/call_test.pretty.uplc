(program 1.1.0 (lam ctx
  [(lam sha256_result_2
    [(lam sha256_result_4
      (force [(force (builtin ifThenElse)) [(lam eq_result_9
          (force [(force (builtin ifThenElse)) eq_result_9 (delay (con bool False)) (delay (con bool True))]))
          [(builtin equalsByteString) sha256_result_2 sha256_result_4]] (delay (error)) (delay (con unit ()))]))
      [(builtin sha2_256) (con bytestring #6666685ccf)]])
    [(builtin sha2_256) (con bytestring #6666685ccf)]]))