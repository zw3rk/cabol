(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam HELLO_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam HELLO_DATUM
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam not_result_7
                                                   (force
                                                     [(force
                                                        (builtin ifThenElse))
                                                       not_result_7
                                                       (delay (con bool False))
                                                       (delay (con bool True))]))
                                                  [(lam x_1_bs_5
                                                     [(builtin equalsByteString)
                                                       x_1_bs_5
                                                       (con bytestring #48656c6c6f2c2043617264616e6f21)])
                                                    [(builtin unBData)
                                                      [(force
                                                         (builtin headList))
                                                        [(force
                                                           (force
                                                             (builtin sndPair)))
                                                          [(builtin unConstrData)
                                                            HELLO_REDEEMER]]]]]]
                                                (delay (error))
                                                (delay
                                                  [(lam ignore_41
                                                     (con unit ()))
                                                    [(lam pair_38
                                                       [(lam txfields_20
                                                          [(lam tl_21
                                                             [(lam tl_22
                                                                [(lam tl_23
                                                                   [(lam tl_24
                                                                    [(lam tl_25
                                                                    [(lam tl_26
                                                                    [(lam tl_27
                                                                    [(lam tl_28
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_10
                                                                    [check_sig_10
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HELLO_DATUM]]]])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam self
                                                                    (lam sigs_8
                                                                    (lam pkh_9
                                                                    [(lam empty_12
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_12
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_14
                                                                    [(lam match_16
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_16
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_18
                                                                    [self
                                                                    rest_18
                                                                    pkh_9])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_8]])]))
                                                                    [(builtin equalsData)
                                                                    sig_14
                                                                    pkh_9]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_8]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_8]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_28]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_27]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_26]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                              txfields_20]])
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           pair_38]])
                                                      [(builtin unConstrData)
                                                        SCRIPT_CONTEXT]]])]))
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