(program 1.1.0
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
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam cc_unwrapped_159
                                                   [(builtin equalsByteString)
                                                     cc_unwrapped_159
                                                     (con bytestring #52454c45415345)])
                                                  [(builtin unBData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          ESCROW_REDEEMER]]]]]
                                                (delay
                                                  [(lam pair_153
                                                     [(lam txfields_135
                                                        [(lam tl_136
                                                           [(lam tl_137
                                                              [(lam tl_138
                                                                 [(lam tl_139
                                                                    [(lam tl_140
                                                                    [(lam tl_141
                                                                    [(lam tl_142
                                                                    [(lam tl_143
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_125
                                                                    [check_sig_125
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
                                                                    (lam sigs_123
                                                                    (lam pkh_124
                                                                    [(lam empty_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_127
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_129
                                                                    [(lam match_131
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_131
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_133
                                                                    [self
                                                                    rest_133
                                                                    pkh_124])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_123]])]))
                                                                    [(builtin equalsData)
                                                                    sig_129
                                                                    pkh_124]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_123]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_123]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_143]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_142]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_141]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_140]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_139]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    tl_138]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  tl_137]])
                                                             [(force
                                                                (builtin tailList))
                                                               tl_136]])
                                                          [(force
                                                             (builtin tailList))
                                                            txfields_135]])
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         pair_153]])
                                                    [(builtin unConstrData)
                                                      SCRIPT_CONTEXT]])
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_121
                                                         [(builtin equalsByteString)
                                                           cc_unwrapped_121
                                                           (con bytestring #524546554e44)])
                                                        [(builtin unBData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                ESCROW_REDEEMER]]]]]
                                                      (delay
                                                        [(lam pair_115
                                                           [(lam txfields_97
                                                              [(lam tl_98
                                                                 [(lam tl_99
                                                                    [(lam tl_100
                                                                    [(lam tl_101
                                                                    [(lam tl_102
                                                                    [(lam tl_103
                                                                    [(lam tl_104
                                                                    [(lam tl_105
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_87
                                                                    [check_sig_87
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
                                                                    (lam sigs_85
                                                                    (lam pkh_86
                                                                    [(lam empty_89
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_89
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_91
                                                                    [(lam match_93
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_93
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_95
                                                                    [self
                                                                    rest_95
                                                                    pkh_86])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_85]])]))
                                                                    [(builtin equalsData)
                                                                    sig_91
                                                                    pkh_86]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_85]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_85]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_105]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_104]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_103]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_102]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_101]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_100]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_99]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    tl_98]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  txfields_97]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               pair_115]])
                                                          [(builtin unConstrData)
                                                            SCRIPT_CONTEXT]])
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_83
                                                               [(builtin equalsByteString)
                                                                 cc_unwrapped_83
                                                                 (con bytestring #415242495452415445)])
                                                              [(builtin unBData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER]]]]]
                                                            (delay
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
                                                                    [(lam ignore_79
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam and_left_78
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    and_left_78
                                                                    (delay
                                                                    [(lam not_result_77
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_77
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam cc_unwrapped_75
                                                                    [(builtin equalsByteString)
                                                                    cc_unwrapped_75
                                                                    (con bytestring #524546554e44)])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER]]]]]]])
                                                                    (delay
                                                                    (con bool False))]))
                                                                    [(lam not_result_71
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_71
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam cc_unwrapped_69
                                                                    [(builtin equalsByteString)
                                                                    cc_unwrapped_69
                                                                    (con bytestring #504159)])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER]]]]]]]]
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
                                                                  SCRIPT_CONTEXT]])
                                                            (delay (error))]))]))]))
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