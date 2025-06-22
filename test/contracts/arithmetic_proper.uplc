(program 1.0.0
(lam DATUM_RECORD
  (lam REDEEMER_RECORD
    (lam SCRIPT_CONTEXT_RECORD
      [(lam TOTAL_PRICE
         (force
           [(builtin ifThenElse)
             [(builtin lessThanInteger)
               [(builtin headList)
                 [(builtin sndPair) [(builtin unConstrData) REDEEMER_RECORD]]]
               TOTAL_PRICE]
             (delay (error))
             (delay (con unit ()))]))
        [(lam y
           [(lam z z)
             [(builtin addInteger)
               [(builtin headList)
                 [(builtin sndPair) [(builtin unConstrData) DATUM_RECORD]]]
               y]])
          [(lam x [(lam c c) [(builtin divideInteger) x (con integer 100)]])
            [(lam f f)
              [(builtin multiplyInteger)
                [(builtin headList)
                  [(builtin sndPair) [(builtin unConstrData) DATUM_RECORD]]]
                [(builtin headList)
                  [(builtin tailList)
                    [(builtin sndPair) [(builtin unConstrData) DATUM_RECORD]]]]]]]]]))))