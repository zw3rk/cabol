(program 1.0.0
(lam CALCULATION_DATUM
  (force
    [(builtin ifThenElse)
      [(lam x
         [(builtin equalsInteger)
           x
           [(builtin headList)
             [(builtin tailList)
               [(builtin tailList)
                 [(builtin sndPair) [(builtin unConstrData) CALCULATION_DATUM]]]]]])
        [(lam b b)
          [(builtin addInteger)
            [(builtin headList)
              [(builtin sndPair) [(builtin unConstrData) CALCULATION_DATUM]]]
            [(builtin headList)
              [(builtin tailList)
                [(builtin sndPair) [(builtin unConstrData) CALCULATION_DATUM]]]]]]]
      (delay (con unit ()))
      (delay (error))])))