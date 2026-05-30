(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam VOTE_CONTEXT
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
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam cc_unwrapped_181
                                                   [(builtin equalsInteger)
                                                     cc_unwrapped_181
                                                     (con integer 0)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          VOTE_REDEEMER]]]]]
                                                (delay
                                                  [(lam ignore_177
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam not_result_162
                                                            (force
                                                              [(force
                                                                 (builtin ifThenElse))
                                                                not_result_162
                                                                (delay
                                                                  (con bool False))
                                                                (delay
                                                                  (con bool True))]))
                                                           [(lam cc_unwrapped_160
                                                              [(builtin equalsInteger)
                                                                cc_unwrapped_160
                                                                (con integer 0)])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]]]]]]
                                                         (delay (error))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_163_int_167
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
                                                                    x_163_int_167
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
                                                                    PROPOSAL_DATUM]]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_170_int_174
                                                                    [(lam eq_result_175
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_175
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_170_int_174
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
                                                                    PROPOSAL_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))]))
                                                    [(lam pair_154
                                                       [(lam txfields_136
                                                          [(lam tl_137
                                                             [(lam tl_138
                                                                [(lam tl_139
                                                                   [(lam tl_140
                                                                    [(lam tl_141
                                                                    [(lam tl_142
                                                                    [(lam tl_143
                                                                    [(lam tl_144
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_126
                                                                    [check_sig_126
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
                                                                    (lam sigs_124
                                                                    (lam pkh_125
                                                                    [(lam empty_128
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_128
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_130
                                                                    [(lam match_132
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_132
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_134
                                                                    [self
                                                                    rest_134
                                                                    pkh_125])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_124]])]))
                                                                    [(builtin equalsData)
                                                                    sig_130
                                                                    pkh_125]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_124]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_124]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_144]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                              txfields_136]])
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           pair_154]])
                                                      [(builtin unConstrData)
                                                        VOTE_CONTEXT]]])
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_122
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_122
                                                           (con integer 1)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                VOTE_REDEEMER]]]]]
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam not_result_85
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   not_result_85
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(lam cc_unwrapped_83
                                                                 [(builtin equalsInteger)
                                                                   cc_unwrapped_83
                                                                   (con integer 0)])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]]]]]]
                                                            (delay (error))
                                                            (delay
                                                              [(lam time_ctx_pair
                                                                 [(lam time_ctx_fields
                                                                    [(lam tl_102
                                                                    [(lam tl_103
                                                                    [(lam tl_104
                                                                    [(lam tl_105
                                                                    [(lam tl_106
                                                                    [(lam tl_107
                                                                    [(lam tl_108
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
                                                                    [(lam expiry_86_int_87
                                                                    [(lam time_valid_89
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_89
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_86_int_87]])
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
                                                                    tl_108]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_107]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_106]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    time_ctx_fields]])
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                [(builtin unConstrData)
                                                                  VOTE_CONTEXT]])]))
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_78
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_78
                                                                 (con integer 2)])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER]]]]]
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam not_result_6
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    not_result_6
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(lam cc_unwrapped_4
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_4
                                                                    (con integer 0)])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM]]]]]]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam time_ctx_pair
                                                                    [(lam time_ctx_fields
                                                                    [(lam tl_22
                                                                    [(lam tl_23
                                                                    [(lam tl_24
                                                                    [(lam tl_25
                                                                    [(lam tl_26
                                                                    [(lam tl_27
                                                                    [(lam tl_28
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
                                                                    [(lam deadline_7_int_8
                                                                    [(lam time_valid_10
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_10
                                                                    (delay
                                                                    [(lam WS_VOTE_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_48_int_51
                                                                    [(builtin lessThanInteger)
                                                                    WS_VOTE_COUNT
                                                                    y_48_int_51])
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_53_int_57
                                                                    [(lam y_54_int_58
                                                                    [(builtin lessThanInteger)
                                                                    y_54_int_58
                                                                    x_53_int_57])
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
                                                                    [(lam x_61_int_65
                                                                    [(lam eq_result_66
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_66
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_61_int_65
                                                                    (con integer 1)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_68_int_72
                                                                    [(lam eq_result_73
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_73
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_68_int_72
                                                                    (con integer 2)]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))]))
                                                                    [(lam x_40_int_43
                                                                    [(lam y_41_int_44
                                                                    [(builtin addInteger)
                                                                    x_40_int_43
                                                                    y_41_int_44])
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
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_7_int_8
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
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    VOTE_CONTEXT]])]))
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