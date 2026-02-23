(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam FAUCET_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam FAUCET_DATUM
                                            [(lam ignore_100
                                               [(lam WS_TIME_SINCE_CLAIM
                                                  [(lam ignore_99
                                                     [(lam ignore_98
                                                        [(lam ignore_97
                                                           (con unit ()))
                                                          [(lam pair_94
                                                             [(lam txfields_88
                                                                [(lam tl_89
                                                                   [(lam tl_90
                                                                    [(lam outputs_65
                                                                    [(lam tl_85
                                                                    [(lam txout_66
                                                                    [(lam pair_82
                                                                    [(lam outfields_67
                                                                    [(lam tl_77
                                                                    [(lam tl_78
                                                                    [(lam outdatum_68
                                                                    [(lam dpair_69
                                                                    [(lam dfields_70
                                                                    [(lam adatum_71
                                                                    [(lam eq_72
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_72
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_71
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    FAUCET_DATUM]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_70]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_69]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_68]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_78]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_77]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_67]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_82]])
                                                                    [(builtin unConstrData)
                                                                    txout_66]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_85]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outputs_65]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_90]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_89]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    txfields_88]])
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 pair_94]])
                                                            [(builtin unConstrData)
                                                              SCRIPT_CONTEXT]]])
                                                       [(lam pair_62
                                                          [(lam txfields_52
                                                             [(lam tl_53
                                                                [(lam tl_54
                                                                   [(lam tl_55
                                                                    [(lam tl_56
                                                                    [(lam mint_49
                                                                    [(lam eq_50
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_50
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    mint_49
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    FAUCET_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_56]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_55]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_54]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    tl_53]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 txfields_52]])
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              pair_62]])
                                                         [(builtin unConstrData)
                                                           SCRIPT_CONTEXT]]])
                                                    (force
                                                      [(force
                                                         (builtin ifThenElse))
                                                        [(lam y_43_int_45
                                                           [(builtin lessThanInteger)
                                                             WS_TIME_SINCE_CLAIM
                                                             y_43_int_45])
                                                          [(builtin unIData)
                                                            [(force
                                                               (builtin headList))
                                                              [(force
                                                                 (builtin tailList))
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  [(builtin unConstrData)
                                                                    FAUCET_DATUM]]]]]]
                                                        (delay (error))
                                                        (delay (con unit ()))])])
                                                 [(lam x_35_int_38
                                                    [(lam y_36_int_39
                                                       [(builtin subtractInteger)
                                                         x_35_int_38
                                                         y_36_int_39])
                                                      [(builtin unIData)
                                                        [(force
                                                           (builtin headList))
                                                          [(force
                                                             (builtin tailList))
                                                            [(force
                                                               (builtin tailList))
                                                              [(force
                                                                 (force
                                                                   (builtin sndPair)))
                                                                [(builtin unConstrData)
                                                                  FAUCET_DATUM]]]]]]])
                                                   [(builtin unIData)
                                                     [(force
                                                        (builtin headList))
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         [(builtin unConstrData)
                                                           SCRIPT_CONTEXT]]]]]])
                                              [(lam pair_31
                                                 [(lam txfields_13
                                                    [(lam tl_14
                                                       [(lam tl_15
                                                          [(lam tl_16
                                                             [(lam tl_17
                                                                [(lam tl_18
                                                                   [(lam tl_19
                                                                    [(lam tl_20
                                                                    [(lam tl_21
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_3
                                                                    [check_sig_3
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    FAUCET_REDEEMER]]]])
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
                                                                    (lam sigs_1
                                                                    (lam pkh_2
                                                                    [(lam empty_5
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_5
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_7
                                                                    [(lam match_9
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_9
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_11
                                                                    [self
                                                                    rest_11
                                                                    pkh_2])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_1]])]))
                                                                    [(builtin equalsData)
                                                                    sig_7
                                                                    pkh_2]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_1]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_1]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_17]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 tl_16]])
                                                            [(force
                                                               (builtin tailList))
                                                              tl_15]])
                                                         [(force
                                                            (builtin tailList))
                                                           tl_14]])
                                                      [(force
                                                         (builtin tailList))
                                                        txfields_13]])
                                                   [(force
                                                      (force (builtin sndPair)))
                                                     pair_31]])
                                                [(builtin unConstrData)
                                                  SCRIPT_CONTEXT]]])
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