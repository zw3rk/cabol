(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam D_CONTEXT
           [(lam v3_ctx_tail1
              [(lam D_REDEEMER
                 [(lam pair_23
                    [(lam txfields_17
                       [(lam tl_18
                          [(lam tl_19
                             [(lam outputs_d_2
                                [(lam outputs_l_3
                                   [(lam txout_4
                                      [(lam pair_12
                                         [(lam outfields_5
                                            [(lam tl_9
                                               [(lam outvalue_6
                                                  [(lam eq_7
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         eq_7
                                                         (delay (con unit ()))
                                                         (delay (error))]))
                                                    [(builtin equalsData)
                                                      outvalue_6
                                                      D_REDEEMER]])
                                                 [(force (builtin headList))
                                                   tl_9]])
                                              [(force (builtin tailList))
                                                outfields_5]])
                                           [(force (force (builtin sndPair)))
                                             pair_12]])
                                        [(builtin unConstrData) txout_4]])
                                     [(force (builtin headList)) outputs_l_3]])
                                  [(builtin unListData) outputs_d_2]])
                               [(force (builtin headList)) tl_19]])
                            [(force (builtin tailList)) tl_18]])
                         [(force (builtin tailList)) txfields_17]])
                      [(force (force (builtin sndPair))) pair_23]])
                   [(builtin unConstrData) D_CONTEXT]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))