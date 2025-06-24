(program 1.0.0
(lam DATUM_RECORD
  [(lam a
     (force
       [(builtin ifThenElse)
         [(builtin lessThanInteger)
           (con integer 1000)
           [(builtin headList)
             [(builtin tailList)
               [(builtin tailList)
                 [(builtin sndPair) [(builtin unConstrData) DATUM_RECORD]]]]]]
         (delay (error))
         (delay (con unit ()))]))
    [(lam x (con unit ()))
      [(builtin addInteger)
        [(builtin headList)
          [(builtin tailList)
            [(builtin tailList)
              [(builtin sndPair) [(builtin unConstrData) DATUM_RECORD]]]]]
        (con integer 100)]]]))