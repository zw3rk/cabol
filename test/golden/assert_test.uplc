(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam D_CONTEXT
           [(lam pair_28
              [(lam txfields_22
                 [(lam tl_23
                    [(lam tl_24
                       [(lam outputs_1
                          [(lam txout_2
                             [(lam pair_18
                                [(lam outfields_3
                                   [(lam tl_13
                                      [(lam tl_14
                                         [(lam outdatum_4
                                            [(lam dpair_5
                                               [(lam dfields_6
                                                  [(lam adatum_7
                                                     [(lam eq_8
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            eq_8
                                                            (delay
                                                              (con unit ()))
                                                            (delay (error))]))
                                                       [(builtin equalsData)
                                                         adatum_7
                                                         (con bytestring #)]])
                                                    [(force (builtin headList))
                                                      dfields_6]])
                                                 [(force
                                                    (force (builtin sndPair)))
                                                   dpair_5]])
                                              [(builtin unConstrData)
                                                outdatum_4]])
                                           [(force (builtin headList)) tl_14]])
                                        [(force (builtin tailList)) tl_13]])
                                     [(force (builtin tailList)) outfields_3]])
                                  [(force (force (builtin sndPair))) pair_18]])
                               [(builtin unConstrData) txout_2]])
                            [(force (builtin headList)) outputs_1]])
                         [(force (builtin headList)) tl_24]])
                      [(force (builtin tailList)) tl_23]])
                   [(force (builtin tailList)) txfields_22]])
                [(force (force (builtin sndPair))) pair_28]])
             [(builtin unConstrData) D_CONTEXT]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))