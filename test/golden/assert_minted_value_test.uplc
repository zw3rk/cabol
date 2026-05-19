(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam D_CONTEXT
           [(lam v3_ctx_tail1
              [(lam D_REDEEMER
                 [(lam pair_15
                    [(lam txfields_5
                       [(lam tl_6
                          [(lam tl_7
                             [(lam tl_8
                                [(lam tl_9
                                   [(lam mint_2
                                      [(lam eq_3
                                         (force
                                           [(force (builtin ifThenElse))
                                             eq_3
                                             (delay (con unit ()))
                                             (delay (error))]))
                                        [(builtin equalsData)
                                          mint_2
                                          D_REDEEMER]])
                                     [(force (builtin headList)) tl_9]])
                                  [(force (builtin tailList)) tl_8]])
                               [(force (builtin tailList)) tl_7]])
                            [(force (builtin tailList)) tl_6]])
                         [(force (builtin tailList)) txfields_5]])
                      [(force (force (builtin sndPair))) pair_15]])
                   [(builtin unConstrData) D_CONTEXT]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))