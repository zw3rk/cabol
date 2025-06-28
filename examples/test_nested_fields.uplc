(program 1.0.0
(lam SCRIPT_CTX
  (lam DATUM
    (lam REDEEMER
      [(lam t
         [(lam s
            [(lam r
               [(lam q
                  [(lam p (con integer 0))
                    (force
                      [(builtin ifThenElse)
                        [(builtin equalsInteger)
                          [(builtin headList)
                            [(builtin sndPair)
                              [(builtin unConstrData) REDEEMER]]]
                          (con integer 0)]
                        (delay
                          (force
                            [(builtin ifThenElse)
                              [(builtin lessThanInteger)
                                [(builtin headList)
                                  [(builtin tailList)
                                    [(builtin sndPair)
                                      [(builtin unConstrData) DATUM]]]]
                                [(builtin headList)
                                  [(builtin tailList)
                                    [(builtin sndPair)
                                      [(builtin unConstrData) SCRIPT_CTX]]]]]
                              (delay
                                [(lam n (con integer 1))
                                  [(lam m (con unit ()))
                                    [(builtin trace)
                                      (con string "Transaction past deadline")]]])
                              (delay (con unit ()))]))
                        (delay (con unit ()))])])
                 (force
                   [(builtin ifThenElse)
                     [(builtin lessThanInteger)
                       [(builtin headList)
                         [(builtin sndPair)
                           [(builtin unConstrData) SCRIPT_CTX]]]
                       [(builtin headList)
                         [(builtin tailList)
                           [(builtin tailList)
                             [(builtin sndPair) [(builtin unConstrData) DATUM]]]]]]
                     (delay (con integer 1))
                     (delay (con unit ()))])])
              (force
                [(builtin ifThenElse)
                  [(builtin lessThanInteger)
                    (con integer 1000000)
                    [(builtin headList)
                      [(builtin sndPair) [(builtin unConstrData) SCRIPT_CTX]]]]
                  (delay
                    [(lam d (con unit ()))
                      [(builtin trace) (con string "High transaction fee")]])
                  (delay (con unit ()))])])
           (force
             [(builtin ifThenElse)
               [(builtin lessThanInteger)
                 [(builtin headList)
                   [(builtin sndPair) [(builtin unConstrData) SCRIPT_CTX]]]
                 (con integer 0)]
               (delay
                 [(lam a (con unit ()))
                   [(builtin trace)
                     (con string "Transaction starts in the past")]])
               (delay (con unit ()))])])
        [(lam x (con unit ()))
          [(builtin trace) (con string "Testing nested field resolution")]]]))))