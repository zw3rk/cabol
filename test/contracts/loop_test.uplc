(program 1.0.0
(lam DATUM_RECORD
  [(lam i
     [(lam j [j (con integer 1)])
       [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
         (lam self
           (lam I
             (force
               [(builtin ifThenElse)
                 [(builtin lessThanInteger) (con integer 3) I]
                 (delay (con unit ()))
                 (delay
                   [(lam h
                      [(lam I [self I])
                        [(builtin addInteger) I (con integer 1)]])
                     [(lam k [k (con integer 1)])
                       [(lam f
                          [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
                         (lam self
                           (lam J
                             (force
                               [(builtin ifThenElse)
                                 [(builtin lessThanInteger) (con integer 3) J]
                                 (delay (con unit ()))
                                 (delay
                                   [(lam g
                                      [(lam J [self J])
                                        [(builtin addInteger)
                                          J
                                          (con integer 1)]])
                                     [(lam f (con unit ()))
                                       [(builtin addInteger)
                                         [(builtin headList)
                                           [(builtin tailList)
                                             [(builtin sndPair)
                                               [(builtin unConstrData)
                                                 DATUM_RECORD]]]]
                                         J]]])])))]]])])))]])
    [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
      (lam self
        (lam I
          (force
            [(builtin ifThenElse)
              [(builtin lessThanInteger)
                [(builtin headList)
                  [(builtin sndPair) [(builtin unConstrData) DATUM_RECORD]]]
                I]
              (delay (con unit ()))
              (delay
                [(lam a
                   [(lam I [self I]) [(builtin addInteger) I (con integer 1)]])
                  [(lam z (con unit ()))
                    [(builtin addInteger)
                      [(builtin headList)
                        [(builtin tailList)
                          [(builtin sndPair)
                            [(builtin unConstrData) DATUM_RECORD]]]]
                      I]]])])))]]))