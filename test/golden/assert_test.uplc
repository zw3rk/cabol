(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam D_CONTEXT
           [(lam aexpdat_1
              [(lam pair_29
                 [(lam txfields_23
                    [(lam tl_24
                       [(lam tl_25
                          [(lam outputs_2
                             [(lam txout_3
                                [(lam pair_19
                                   [(lam outfields_4
                                      [(lam tl_14
                                         [(lam tl_15
                                            [(lam outdatum_5
                                               [(lam dpair_6
                                                  [(lam dfields_7
                                                     [(lam adatum_8
                                                        [(lam eq_9
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               eq_9
                                                               (delay
                                                                 (con unit ()))
                                                               (delay (error))]))
                                                          [(builtin equalsData)
                                                            adatum_8
                                                            aexpdat_1]])
                                                       [(force
                                                          (builtin headList))
                                                         dfields_7]])
                                                    [(force
                                                       (force
                                                         (builtin sndPair)))
                                                      dpair_6]])
                                                 [(builtin unConstrData)
                                                   outdatum_5]])
                                              [(force (builtin headList))
                                                tl_15]])
                                           [(force (builtin tailList)) tl_14]])
                                        [(force (builtin tailList))
                                          outfields_4]])
                                     [(force (force (builtin sndPair)))
                                       pair_19]])
                                  [(builtin unConstrData) txout_3]])
                               [(force (builtin headList)) outputs_2]])
                            [(force (builtin headList)) tl_25]])
                         [(force (builtin tailList)) tl_24]])
                      [(force (builtin tailList)) txfields_23]])
                   [(force (force (builtin sndPair))) pair_29]])
                [(builtin unConstrData) D_CONTEXT]])
             [(builtin bData) (con bytestring #)]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))