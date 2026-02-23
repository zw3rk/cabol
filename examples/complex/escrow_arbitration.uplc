(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam ESCROW_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam ESCROW_DATUM
                                            [(lam ignore_142 (con unit ()))
                                              (force
                                                [(force (builtin ifThenElse))
                                                  [(builtin equalsInteger)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          ESCROW_REDEEMER]]]
                                                    (con string "RELEASE")]
                                                  (delay
                                                    [(lam pair_138
                                                       [(lam txfields_120
                                                          [(lam tl_121
                                                             [(lam tl_122
                                                                [(lam tl_123
                                                                   [(lam tl_124
                                                                    [(lam tl_125
                                                                    [(lam tl_126
                                                                    [(lam tl_127
                                                                    [(lam tl_128
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_110
                                                                    [check_sig_110
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM]]]]])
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
                                                                    (lam sigs_108
                                                                    (lam pkh_109
                                                                    [(lam empty_112
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_112
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_114
                                                                    [(lam match_116
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_116
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_118
                                                                    [self
                                                                    rest_118
                                                                    pkh_109])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_108]])]))
                                                                    [(builtin equalsData)
                                                                    sig_114
                                                                    pkh_109]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_108]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_108]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_128]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_127]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_126]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_125]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_124]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_123]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    tl_122]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 tl_121]])
                                                            [(force
                                                               (builtin tailList))
                                                              txfields_120]])
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           pair_138]])
                                                      [(builtin unConstrData)
                                                        SCRIPT_CONTEXT]])
                                                  (delay
                                                    (force
                                                      [(force
                                                         (builtin ifThenElse))
                                                        [(builtin equalsInteger)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                ESCROW_REDEEMER]]]
                                                          (con string "REFUND")]
                                                        (delay
                                                          [(lam pair_104
                                                             [(lam txfields_86
                                                                [(lam tl_87
                                                                   [(lam tl_88
                                                                    [(lam tl_89
                                                                    [(lam tl_90
                                                                    [(lam tl_91
                                                                    [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam tl_94
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_76
                                                                    [check_sig_76
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM]]]])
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
                                                                    (lam sigs_74
                                                                    (lam pkh_75
                                                                    [(lam empty_78
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_78
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_80
                                                                    [(lam match_82
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_82
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_84
                                                                    [self
                                                                    rest_84
                                                                    pkh_75])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_74]])]))
                                                                    [(builtin equalsData)
                                                                    sig_80
                                                                    pkh_75]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_74]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_74]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_94]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_93]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_92]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_91]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_90]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_89]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_88]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_87]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    txfields_86]])
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 pair_104]])
                                                            [(builtin unConstrData)
                                                              SCRIPT_CONTEXT]])
                                                        (delay
                                                          (force
                                                            [(force
                                                               (builtin ifThenElse))
                                                              [(builtin equalsInteger)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER]]]
                                                                (con string "ARBITRATE")]
                                                              (delay
                                                                [(lam ignore_72
                                                                   [(lam ignore_71
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam and_left_70
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    and_left_70
                                                                    (delay
                                                                    [(lam not_result_69
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_69
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER]]]]
                                                                    (con string "REFUND")]])
                                                                    (delay
                                                                    (con bool False))]))
                                                                    [(lam not_result_67
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_67
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER]]]]
                                                                    (con string "PAY")]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_63
                                                                    [(lam txfields_45
                                                                    [(lam tl_46
                                                                    [(lam tl_47
                                                                    [(lam tl_48
                                                                    [(lam tl_49
                                                                    [(lam tl_50
                                                                    [(lam tl_51
                                                                    [(lam tl_52
                                                                    [(lam tl_53
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_35
                                                                    [check_sig_35
                                                                    sig_list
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
                                                                    ESCROW_DATUM]]]]]])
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
                                                                    (lam sigs_33
                                                                    (lam pkh_34
                                                                    [(lam empty_37
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_37
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_39
                                                                    [(lam match_41
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_41
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_43
                                                                    [self
                                                                    rest_43
                                                                    pkh_34])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_33]])]))
                                                                    [(builtin equalsData)
                                                                    sig_39
                                                                    pkh_34]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_33]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_33]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_53]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_52]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_51]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_50]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_49]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_48]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_47]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_46]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_45]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_63]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]]])
                                                                  [(lam time_ctx_pair
                                                                    [(lam time_ctx_fields
                                                                    [(lam tl_16
                                                                    [(lam tl_17
                                                                    [(lam tl_18
                                                                    [(lam tl_19
                                                                    [(lam tl_20
                                                                    [(lam tl_21
                                                                    [(lam tl_22
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_lb_data
                                                                    [(lam time_lb_pair
                                                                    [(lam time_lb_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_start
                                                                    [(lam deadline_1_int_2
                                                                    [(lam time_valid_4
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_4
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_1_int_2
                                                                    time_range_start]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM]]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_17]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_16]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]]])
                                                              (delay (error))]))]))])])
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