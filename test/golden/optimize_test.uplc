(program 1.0.0
(lam OPTIMIZE_DATUM
  (force
    [(builtin ifThenElse)
      [(builtin lessThanInteger)
        (con integer 1000)
        [(builtin headList)
          [(builtin sndPair) [(builtin unConstrData) OPTIMIZE_DATUM]]]]
      (delay (error))
      (delay (con unit ()))])))