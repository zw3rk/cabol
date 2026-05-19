(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam D_CONTEXT
           [(lam v3_ctx_tail1
              [(lam D_REDEEMER
                 [(lam pair_15
                    [(lam txfields_9
                       [(lam tl_10
                          [(lam tl_11
                             [(lam outputs_d_2
                                [(lam outputs_l_3
                                   [(lam txout_4
                                      [(lam eq_5
                                         (force
                                           [(force (builtin ifThenElse))
                                             eq_5
                                             (delay (con unit ()))
                                             (delay (error))]))
                                        [(builtin equalsData)
                                          txout_4
                                          D_REDEEMER]])
                                     [(force (builtin headList)) outputs_l_3]])
                                  [(builtin unListData) outputs_d_2]])
                               [(force (builtin headList)) tl_11]])
                            [(force (builtin tailList)) tl_10]])
                         [(force (builtin tailList)) txfields_9]])
                      [(force (force (builtin sndPair))) pair_15]])
                   [(builtin unConstrData) D_CONTEXT]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))