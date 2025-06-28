(program 1.0.0
(lam CONTRACT_DATUM
  [(lam FIELD1
     [(lam FIELD2
        [(lam FIELD3
           [(lam FIELD1
              [(lam FIELD2
                 [(lam FIELD3
                    (force
                      [(builtin ifThenElse)
                        [(builtin lessThanInteger)
                          [(builtin headList)
                            [(builtin tailList)
                              [(builtin sndPair)
                                [(builtin unConstrData) CONTRACT_DATUM]]]]
                          [(builtin headList)
                            [(builtin sndPair)
                              [(builtin unConstrData) CONTRACT_DATUM]]]]
                        (delay
                          (force
                            [(builtin ifThenElse)
                              [(builtin lessThanInteger)
                                [(builtin headList)
                                  [(builtin tailList)
                                    [(builtin tailList)
                                      [(builtin sndPair)
                                        [(builtin unConstrData) CONTRACT_DATUM]]]]]
                                [(builtin headList)
                                  [(builtin tailList)
                                    [(builtin sndPair)
                                      [(builtin unConstrData) CONTRACT_DATUM]]]]]
                              (delay (error))
                              (delay (con unit ()))]))
                        (delay (con unit ()))]))
                   [(builtin addInteger)
                     [(builtin headList)
                       [(builtin tailList)
                         [(builtin tailList)
                           [(builtin sndPair)
                             [(builtin unConstrData) CONTRACT_DATUM]]]]]
                     [(builtin headList)
                       [(builtin sndPair)
                         [(builtin unConstrData) CONTRACT_DATUM]]]]])
                [(builtin addInteger)
                  [(builtin headList)
                    [(builtin tailList)
                      [(builtin sndPair)
                        [(builtin unConstrData) CONTRACT_DATUM]]]]
                  [(builtin headList)
                    [(builtin tailList)
                      [(builtin tailList)
                        [(builtin sndPair)
                          [(builtin unConstrData) CONTRACT_DATUM]]]]]]])
             [(builtin addInteger)
               [(builtin headList)
                 [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]
               [(builtin headList)
                 [(builtin tailList)
                   [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]]])
          [(builtin addInteger)
            [(builtin headList)
              [(builtin tailList)
                [(builtin tailList)
                  [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]]
            (con integer 3)]])
       [(builtin addInteger)
         [(builtin headList)
           [(builtin tailList)
             [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]]
         (con integer 2)]])
    [(builtin addInteger)
      [(builtin headList)
        [(builtin sndPair) [(builtin unConstrData) CONTRACT_DATUM]]]
      (con integer 1)]]))