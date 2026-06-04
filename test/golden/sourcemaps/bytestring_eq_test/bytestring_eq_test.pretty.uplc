(program 1.1.0 (lam ctx
  (force [(force (builtin ifThenElse)) [(lam eq_result_5
      (force [(force (builtin ifThenElse)) eq_result_5 (delay (con bool False)) (delay (con bool True))]))
      [(builtin equalsByteString) (con bytestring #666661c935) (con bytestring #666661c935)]] (delay (error)) (delay (force [(force (builtin ifThenElse)) [(builtin equalsByteString) (con bytestring #666661c935) (con bytestring #666672f229)] (delay (error)) (delay (con unit ()))]))])))