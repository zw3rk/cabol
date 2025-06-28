(program 1.0.0
(lam CONTRACT_DATUM
  (force
    [(builtin ifThenElse)
      [(builtin equalsInteger)
        [(builtin headList)
          [(builtin tailList)
            [(builtin tailList)
              [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]]
        [(builtin headList)
          [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]
      (delay (error))
      (delay (con unit ()))])))