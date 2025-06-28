(program 1.0.0
(lam TIME_DATUM
  [(lam x
     [(lam EXPIRY
        [(lam b
           (force
             [(builtin ifThenElse) b (delay (con unit ())) (delay (error))]))
          [(builtin lessThanInteger) [(builtin headList) TIME_DATUM] EXPIRY]])
       [(builtin addInteger)
         [(builtin headList)
           [(builtin tailList)
             [(builtin sndPair) [(builtin unConstrData) TIME_DATUM]]]]
         (con integer 31536000)]])
    [(builtin lessThanInteger)
      [(builtin headList)
        [(builtin sndPair) [(builtin unConstrData) TIME_DATUM]]]
      [(builtin headList) TIME_DATUM]]]))