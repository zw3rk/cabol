(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam NFT_CONTEXT
           [(lam ignore_76
              [(lam ignore_74
                 [(lam WS_MINTED_ASSET_QTY
                    [(lam ignore_73 (con unit ()))
                      (force
                        [(force (builtin ifThenElse))
                          [(lam eq_result_72
                             (force
                               [(force (builtin ifThenElse))
                                 eq_result_72
                                 (delay (con bool False))
                                 (delay (con bool True))]))
                            [(builtin equalsInteger)
                              WS_MINTED_ASSET_QTY
                              (con integer 1)]]
                          (delay (error))
                          (delay (con unit ()))])])
                   [(lam tail_66 [(force (builtin headList)) tail_66])
                     [(force (builtin tailList))
                       [(force (builtin headList))
                         [(force (builtin tailList))
                           [(force (builtin tailList))
                             [(force (force (builtin sndPair)))
                               [(builtin unConstrData) NFT_CONTEXT]]]]]]]])
                (force
                  [(force (builtin ifThenElse))
                    [(lam eq_result_64
                       (force
                         [(force (builtin ifThenElse))
                           eq_result_64
                           (delay (con bool False))
                           (delay (con bool True))]))
                      [(builtin equalsInteger) (con integer 0) (con integer 1)]]
                    (delay (error))
                    (delay (con unit ()))])])
             (force
               [(force (builtin ifThenElse))
                 [(lam eq_result_17
                    (force
                      [(force (builtin ifThenElse))
                        eq_result_17
                        (delay (con bool False))
                        (delay (con bool True))]))
                   [(builtin equalsInteger) (con integer 0) (con integer 1)]]
                 (delay (error))
                 (delay (con unit ()))])])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))