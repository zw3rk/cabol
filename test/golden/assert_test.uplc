(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam D_CONTEXT
           [(lam aexpdat_1
              [(lam pair_31
                 [(lam txfields_25
                    [(lam tl_26
                       [(lam tl_27
                          [(lam outputs_d_2
                             [(lam outputs_l_3
                                [(lam txout_4
                                   [(lam pair_20
                                      [(lam outfields_5
                                         [(lam tl_15
                                            [(lam tl_16
                                               [(lam outdatum_6
                                                  [(lam dpair_7
                                                     [(lam dfields_8
                                                        [(lam adatum_9
                                                           [(lam eq_10
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  eq_10
                                                                  (delay
                                                                    (con unit ()))
                                                                  (delay
                                                                    (error))]))
                                                             [(builtin equalsData)
                                                               adatum_9
                                                               aexpdat_1]])
                                                          [(force
                                                             (builtin headList))
                                                            dfields_8]])
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         dpair_7]])
                                                    [(builtin unConstrData)
                                                      outdatum_6]])
                                                 [(force (builtin headList))
                                                   tl_16]])
                                              [(force (builtin tailList))
                                                tl_15]])
                                           [(force (builtin tailList))
                                             outfields_5]])
                                        [(force (force (builtin sndPair)))
                                          pair_20]])
                                     [(builtin unConstrData) txout_4]])
                                  [(force (builtin headList)) outputs_l_3]])
                               [(builtin unListData) outputs_d_2]])
                            [(force (builtin headList)) tl_27]])
                         [(force (builtin tailList)) tl_26]])
                      [(force (builtin tailList)) txfields_25]])
                   [(force (force (builtin sndPair))) pair_31]])
                [(builtin unConstrData) D_CONTEXT]])
             [(builtin bData) (con bytestring #6f6b)]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))