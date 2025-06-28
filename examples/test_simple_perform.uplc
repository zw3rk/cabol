(program 1.0.0
(lam INPUT_DATA
  [(lam h
     [(lam g
        [(lam i
           [(lam f
              [(lam e
                 [(lam d (con unit ()))
                   [(builtin trace) (con string "Values initialized")]])
                (con integer 0)])
             [(lam c (con unit ()))
               [(builtin trace) (con string "Final result")]]])
          [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
            (lam self
              [(con integer 0)
                (force
                  [(builtin ifThenElse)
                    [(builtin lessThanInteger)
                      [(builtin headList)
                        [(builtin sndPair) [(builtin unConstrData) INPUT_DATA]]]
                      (con integer 0)]
                    (delay (con unit ()))
                    (delay
                      [(lam b
                         [(lam COUNTER [self COUNTER])
                           [(builtin addInteger)
                             (con integer 0)
                             (con integer 1)]])
                        [(lam a (con unit ()))
                          [(builtin addInteger)
                            (con integer 0)
                            (con integer 0)]]])])])]])
       INIT_VALUES])
    [(lam x (con unit ()))
      [(builtin trace) (con string "Starting simple PERFORM test")]]]))