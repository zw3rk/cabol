(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam VOTE_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam PROPOSAL_DATUM
                                            [(lam ignore_180 (con unit ()))
                                              (force
                                                [(force (builtin ifThenElse))
                                                  [(builtin equalsInteger)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          VOTE_REDEEMER]]]
                                                    (con string "CREATE")]
                                                  (delay
                                                    [(lam ignore_178
                                                       [(lam ignore_177
                                                          (force
                                                            [(force
                                                               (builtin ifThenElse))
                                                              [(lam or_left_176
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    or_left_176
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam x_170_int_173
                                                                    [(lam eq_result_174
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_174
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_170_int_173
                                                                    (con integer 0)]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]]]])]))
                                                                [(lam x_164_int_167
                                                                   [(lam eq_result_168
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_168
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_164_int_167
                                                                    (con integer 0)]])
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
                                                                    PROPOSAL_DATUM]]]]]]]]]
                                                              (delay (error))
                                                              (delay
                                                                (con unit ()))]))
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             [(lam not_result_163
                                                                (force
                                                                  [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_163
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
                                                                    (builtin tailList))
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
                                                                    PROPOSAL_DATUM]]]]]]]]
                                                                 (con string "ACTIVE")]]
                                                             (delay (error))
                                                             (delay
                                                               (con unit ()))])])
                                                      [(lam pair_159
                                                         [(lam txfields_141
                                                            [(lam tl_142
                                                               [(lam tl_143
                                                                  [(lam tl_144
                                                                    [(lam tl_145
                                                                    [(lam tl_146
                                                                    [(lam tl_147
                                                                    [(lam tl_148
                                                                    [(lam tl_149
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_131
                                                                    [check_sig_131
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]])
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
                                                                    (lam sigs_129
                                                                    (lam pkh_130
                                                                    [(lam empty_133
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_133
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_135
                                                                    [(lam match_137
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_137
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_139
                                                                    [self
                                                                    rest_139
                                                                    pkh_130])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_129]])]))
                                                                    [(builtin equalsData)
                                                                    sig_135
                                                                    pkh_130]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_129]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_129]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_149]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_148]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_147]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_146]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_145]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_144]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_143]])
                                                                 [(force
                                                                    (builtin tailList))
                                                                   tl_142]])
                                                              [(force
                                                                 (builtin tailList))
                                                                txfields_141]])
                                                           [(force
                                                              (force
                                                                (builtin sndPair)))
                                                             pair_159]])
                                                        [(builtin unConstrData)
                                                          SCRIPT_CONTEXT]]])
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
                                                                VOTE_REDEEMER]]]
                                                          (con string "VOTE")]
                                                        (delay
                                                          [(lam ignore_127
                                                             [(lam ignore_126
                                                                [(lam ignore_125
                                                                   (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam and_left_124
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    and_left_124
                                                                    (delay
                                                                    [(lam not_result_123
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_123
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
                                                                    VOTE_REDEEMER]]]]
                                                                    (con string "NO")]])
                                                                    (delay
                                                                    (con bool False))]))
                                                                    [(lam not_result_121
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_121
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
                                                                    VOTE_REDEEMER]]]]
                                                                    (con string "YES")]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))])])
                                                               [(lam time_ctx_pair
                                                                  [(lam time_ctx_fields
                                                                    [(lam tl_81
                                                                    [(lam tl_82
                                                                    [(lam tl_83
                                                                    [(lam tl_84
                                                                    [(lam tl_85
                                                                    [(lam tl_86
                                                                    [(lam tl_87
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_ub_tail
                                                                    [(lam time_ub_data
                                                                    [(lam time_ub_pair
                                                                    [(lam time_ub_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_end
                                                                    [(lam expiry_65_int_66
                                                                    [(lam time_valid_68
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_68
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_65_int_66]])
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
                                                                    PROPOSAL_DATUM]]]]]]])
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
                                                                    time_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_87]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_86]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_85]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_84]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_83]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_82]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_81]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                 [(builtin unConstrData)
                                                                   SCRIPT_CONTEXT]]])
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                [(lam not_result_64
                                                                   (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_64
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
                                                                    (builtin tailList))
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
                                                                    PROPOSAL_DATUM]]]]]]]]
                                                                    (con string "ACTIVE")]]
                                                                (delay (error))
                                                                (delay
                                                                  (con unit ()))])])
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
                                                                    VOTE_REDEEMER]]]
                                                                (con string "TALLY")]
                                                              (delay
                                                                [(lam ignore_61
                                                                   [(lam ignore_60
                                                                    [(lam WS_VOTE_COUNT
                                                                    [(lam ignore_59
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_48_int_51
                                                                    [(lam y_49_int_52
                                                                    [(builtin lessThanInteger)
                                                                    y_49_int_52
                                                                    x_48_int_51])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]]]])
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
                                                                    PROPOSAL_DATUM]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam not_result_56
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_56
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
                                                                    (builtin tailList))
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
                                                                    PROPOSAL_DATUM]]]]]]]]
                                                                    (con string "PASSED")]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam not_result_58
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_58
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
                                                                    (builtin tailList))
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
                                                                    PROPOSAL_DATUM]]]]]]]]
                                                                    (con string "FAILED")]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_44_int_46
                                                                    [(builtin lessThanInteger)
                                                                    WS_VOTE_COUNT
                                                                    y_44_int_46])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))])])
                                                                    [(lam x_36_int_39
                                                                    [(lam y_37_int_40
                                                                    [(lam result_38
                                                                    result_38)
                                                                    [(builtin addInteger)
                                                                    x_36_int_39
                                                                    y_37_int_40]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]]]])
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
                                                                    PROPOSAL_DATUM]]]]]]]]])
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam not_result_34
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_34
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
                                                                    (builtin tailList))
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
                                                                    PROPOSAL_DATUM]]]]]]]]
                                                                    (con string "ACTIVE")]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))])])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]])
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