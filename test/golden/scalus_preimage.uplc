(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam PREIMAGE_CONTEXT
           [(lam v3_ctx_tail1
              [(lam PREIMAGE_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam PREIMAGE_DATUM
                                            [(lam carg_uw_1
                                               [(lam sha256_result_3
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam y_6_bs_9
                                                         [(lam eq_result_10
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                eq_result_10
                                                                (delay
                                                                  (con bool False))
                                                                (delay
                                                                  (con bool True))]))
                                                           [(builtin equalsByteString)
                                                             sha256_result_3
                                                             y_6_bs_9]])
                                                        [(builtin unBData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                PREIMAGE_DATUM]]]]]
                                                      (delay (error))
                                                      (delay
                                                        [(lam WS_SIG_COUNT
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam eq_result_42
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_42
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin equalsInteger)
                                                                   WS_SIG_COUNT
                                                                   (con integer 1)]]
                                                               (delay (error))
                                                               (delay
                                                                 (con unit ()))]))
                                                          [(lam pair_35
                                                             [(lam txfields_17
                                                                [(lam tl_18
                                                                   [(lam tl_19
                                                                    [(lam tl_20
                                                                    [(lam tl_21
                                                                    [(lam tl_22
                                                                    [(lam tl_23
                                                                    [(lam tl_24
                                                                    [(lam tl_25
                                                                    [(lam fld_14
                                                                    [(lam fld_list_15
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam length_rec
                                                                    (lam lst
                                                                    (lam acc
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst]
                                                                    (delay acc)
                                                                    (delay
                                                                    [length_rec
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst]
                                                                    [(builtin addInteger)
                                                                    acc
                                                                    (con integer 1)]])]))))
                                                                    fld_list_15
                                                                    (con integer 0)])
                                                                    [(builtin unListData)
                                                                    fld_14]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_25]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_24]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_23]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_22]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_21]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_20]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_19]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_18]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    txfields_17]])
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 pair_35]])
                                                            [(builtin unConstrData)
                                                              PREIMAGE_CONTEXT]]])]))
                                                 [(builtin sha2_256) carg_uw_1]])
                                              [(builtin unBData)
                                                [(force (builtin headList))
                                                  [(force
                                                     (force (builtin sndPair)))
                                                    [(builtin unConstrData)
                                                      PREIMAGE_REDEEMER]]]]])
                                           [(force (builtin headList))
                                             v3_md_fields]])
                                        [(force (force (builtin sndPair)))
                                          v3_md_pair]])
                                     [(builtin unConstrData) v3_maybeDatum]])
                                  [(force (builtin headList)) v3_si_tail]])
                               [(force (builtin tailList)) v3_si_fields]])
                            [(force (force (builtin sndPair))) v3_si_pair]])
                         [(builtin unConstrData) v3_scriptInfo]])
                      [(force (builtin headList)) v3_ctx_tail2]])
                   [(force (builtin tailList)) v3_ctx_tail1]])
                [(force (builtin headList)) v3_ctx_tail1]])
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))