(program 1.0.0
(lam ARRAY_DATUM
  (force
    [(builtin ifThenElse)
      [(lam x
         [(builtin equalsInteger)
           x
           [(builtin headList)
             [(builtin tailList)
               [(builtin tailList)
                 [(builtin sndPair) [(builtin unConstrData) ARRAY_DATUM]]]]]])
        [(lam z z)
          [(builtin headList)
            [(builtin headList)
              [(builtin sndPair) [(builtin unConstrData) ARRAY_DATUM]]]]]]
      (delay (con unit ()))
      (delay (error))])))