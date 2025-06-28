(program 1.0.0
(lam INPUT_DATA
  [(lam q
     [(lam y
        [(lam b
           [(lam p (con integer 0))
             [(lam n (con unit ()))
               [(builtin trace) (con string "Character count complete")]]])
          [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
            (lam self
              (lam c
                (lam d
                  [(lam e
                     (force
                       [(builtin ifThenElse)
                         [(builtin equalsInteger) e (con integer 0)]
                         (delay d)
                         (delay
                           [(lam f
                              [(lam g
                                 [(lam h
                                    (force
                                      [(builtin ifThenElse)
                                        g
                                        (delay
                                          [(lam m [self h m])
                                            [(builtin addInteger)
                                              d
                                              (con integer 1)]])
                                        (delay [self h d])]))
                                   [(builtin tailList) c]])
                                [(builtin equalsInteger) f SEARCH_CHAR]])
                             [(builtin headList) c]])]))
                    [(lam f [(lam x [f [x x]]) (lam x [f [x x]])])
                      (lam length_rec
                        (lam lst
                          (lam acc
                            [(force (builtin ifThenElse))
                              [(force (builtin nullList)) lst]
                              acc
                              [length_rec
                                [(force (builtin tailList)) lst]
                                [(force (builtin addInteger))
                                  acc
                                  (con integer 1)]]])))
                      c
                      (con integer 0)]])))]])
       [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
         placeholder]])
    [(lam x (con unit ()))
      [(builtin trace) (con string "Testing INSPECT with ALL")]]]))