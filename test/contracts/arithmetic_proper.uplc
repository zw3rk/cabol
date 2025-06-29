(program 1.0.0
(lam CALCULATION_DATUM
  (lam CALCULATION_REDEEMER
    (lam CALCULATION_CONTEXT
      [(lam TOTAL_PRICE
         (force
           [(builtin ifThenElse)
             [(builtin lessThanInteger)
               [(builtin headList)
                 [(builtin sndPair)
                   [(builtin unConstrData) CALCULATION_REDEEMER]]]
               TOTAL_PRICE]
             (delay (error))
             (delay (con unit ()))]))
        [(lam y
           [(builtin addInteger)
             [(builtin headList)
               [(builtin sndPair) [(builtin unConstrData) CALCULATION_DATUM]]]
             y])
          [(lam x [(builtin divideInteger) x (con integer 100)])
            [(builtin multiplyInteger)
              [(builtin headList)
                [(builtin sndPair) [(builtin unConstrData) CALCULATION_DATUM]]]
              [(builtin headList)
                [(builtin tailList)
                  [(builtin sndPair)
                    [(builtin unConstrData) CALCULATION_DATUM]]]]]]]]))))