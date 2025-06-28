(program 1.0.0
(lam MULTISIG_DATUM
  (lam MULTISIG_REDEEMER
    (lam MULTISIG_CONTEXT
      [(lam i
         (force
           [(builtin ifThenElse)
             [(builtin lessThanInteger) (con integer 0) (con integer 2)]
             (delay (error))
             (delay (con unit ()))]))
        [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
          (lam self
            [(con integer 0)
              (force
                [(builtin ifThenElse)
                  [(builtin lessThanInteger) (con integer 3) (con integer 0)]
                  (delay (con unit ()))
                  (delay
                    [(lam m
                       [(lam WS_SIGNER_INDEX [self WS_SIGNER_INDEX])
                         [(builtin addInteger) (con integer 0) (con integer 1)]])
                      (force
                        [(builtin ifThenElse)
                          [(lam a
                             [a
                               [(builtin headList) MULTISIG_CONTEXT]
                               [(lam z z)
                                 [(builtin headList)
                                   [(builtin headList) MULTISIG_DATUM]]]])
                            [(lam f
                               [(lam x [f (delay [x x])])
                                 (lam x [f (delay [x x])])])
                              (lam self
                                (lam b
                                  (lam c
                                    [(lam d
                                       (force
                                         [(builtin ifThenElse)
                                           [(builtin equalsInteger)
                                             d
                                             (con integer 0)]
                                           (delay (lam t (lam f f)))
                                           (delay
                                             [(lam e
                                                [(lam f
                                                   (force
                                                     [(builtin ifThenElse)
                                                       f
                                                       (delay
                                                         (lam t (lam f t)))
                                                       (delay
                                                         [(lam g [self g c])
                                                           [(builtin tailList)
                                                             b]])]))
                                                  [(builtin equalsInteger) e c]])
                                               [(builtin headList) b]])]))
                                      [(lam f
                                         [(lam x [f [x x]]) (lam x [f [x x]])])
                                        (lam length_rec
                                          (lam lst
                                            (lam acc
                                              [(force (builtin ifThenElse))
                                                [(force (builtin nullList))
                                                  lst]
                                                acc
                                                [length_rec
                                                  [(force (builtin tailList))
                                                    lst]
                                                  [(force (builtin addInteger))
                                                    acc
                                                    (con integer 1)]]])))
                                        b
                                        (con integer 0)]])))]]
                          (delay
                            [(lam h (con unit ()))
                              [(builtin addInteger)
                                (con integer 0)
                                (con integer 1)]])
                          (delay (con unit ()))])])])])]]))))