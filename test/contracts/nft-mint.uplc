(program 1.0.0
(lam MINT_REDEEMER
  (lam MINT_DATUM
    (lam NFT_CONTEXT
      [(lam x
         [(lam w
            [(lam v
               [(lam WS_MINTED_ASSET_QTY
                  (force
                    [(builtin ifThenElse)
                      [(lam u
                         (force
                           [(builtin ifThenElse)
                             u
                             (delay (lam t (lam f f)))
                             (delay (lam t (lam f t)))]))
                        [(builtin equalsInteger)
                          WS_MINTED_ASSET_QTY
                          (con integer 1)]]
                      (delay (error))
                      (delay (con unit ()))]))
                 [(lam q [(builtin headList) q])
                   [(builtin tailList) [(builtin headList) NFT_CONTEXT]]]])
              (force
                [(builtin ifThenElse)
                  [(lam p
                     (force
                       [(builtin ifThenElse)
                         p
                         (delay (lam t (lam f f)))
                         (delay (lam t (lam f t)))]))
                    [(builtin equalsInteger) (con integer 1) (con integer 1)]]
                  (delay (error))
                  (delay (con unit ()))])])
           (force
             [(builtin ifThenElse)
               [(lam h
                  (force
                    [(builtin ifThenElse)
                      h
                      (delay (lam t (lam f f)))
                      (delay (lam t (lam f t)))]))
                 [(builtin equalsInteger) (con integer 0) (con integer 1)]]
               (delay (error))
               (delay (con unit ()))])])
        [(lam f [(lam x [f (delay [x x])]) (lam x [f (delay [x x])])])
          (lam self
            (lam y
              (lam z
                [(lam a
                   (force
                     [(builtin ifThenElse)
                       [(builtin equalsInteger) a (con integer 0)]
                       (delay z)
                       (delay
                         [(lam b
                            [(lam c
                               [(lam d
                                  (force
                                    [(builtin ifThenElse)
                                      c
                                      (delay
                                        [(lam e [self d e])
                                          [(builtin addInteger)
                                            z
                                            (con integer 1)]])
                                      (delay [self d z])]))
                                 [(builtin tailList) y]])
                              [(builtin equalsInteger) b MINT_AUTHORITY_UTXO]])
                           [(builtin headList) y]])]))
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
                    y
                    (con integer 0)]])))]]))))