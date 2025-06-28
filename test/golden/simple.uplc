(program 1.0.0
(lam CONTRACT_DATUM
  (lam CONTRACT_REDEEMER
    (lam CONTRACT_CONTEXT
      (force
        [(builtin ifThenElse)
          [(builtin lessThanInteger)
            (con integer 1000)
            [(builtin headList)
              [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]
          (delay (error))
          (delay (con unit ()))])))))