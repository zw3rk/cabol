(program 1.0.0
(lam CONTRACT_DATUM
  [(lam a
     (force
       [(builtin ifThenElse)
         [(builtin lessThanInteger)
           (con integer 1000)
           [(builtin headList)
             [(builtin tailList)
               [(builtin tailList)
                 [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]]]
         (delay (error))
         (delay (con unit ()))]))
    [(lam x (con unit ()))
      [(builtin addInteger)
        [(builtin headList)
          [(builtin tailList)
            [(builtin tailList)
              [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]]
        (con integer 100)]]]))