(program 1.0.0
(lam DATUM_RECORD
  (lam REDEEMER_RECORD
    (lam SCRIPT_CONTEXT_RECORD
      (force
        [(builtin ifThenElse)
          [(builtin lessThanInteger)
            (con integer 1000)
            [(builtin headList)
              [(builtin sndPair) [(builtin unConstrData) DATUM_RECORD]]]]
          (delay (error))
          (delay (con unit ()))])))))