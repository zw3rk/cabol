(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam HTLC_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam HTLC_DATUM
                                            [(lam ignore_120 (con unit ()))
                                              (force
                                                [(force (builtin ifThenElse))
                                                  [(lam cc_unwrapped_118
                                                     [(builtin equalsByteString)
                                                       cc_unwrapped_118
                                                       (con bytestring #434c41494d)])
                                                    [(builtin unBData)
                                                      [(force
                                                         (builtin headList))
                                                        [(force
                                                           (force
                                                             (builtin sndPair)))
                                                          [(builtin unConstrData)
                                                            HTLC_REDEEMER]]]]]
                                                  (delay
                                                    [(lam carg_uw_71
                                                       [(lam sha256_result_73
                                                          (force
                                                            [(force
                                                               (builtin ifThenElse))
                                                              [(lam y_76_bs_79
                                                                 [(lam eq_result_80
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_80
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                   [(builtin equalsByteString)
                                                                    sha256_result_73
                                                                    y_76_bs_79]])
                                                                [(builtin unBData)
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
                                                                    HTLC_DATUM]]]]]]]
                                                              (delay (error))
                                                              (delay
                                                                [(lam pair_112
                                                                   [(lam txfields_94
                                                                    [(lam tl_95
                                                                    [(lam tl_96
                                                                    [(lam tl_97
                                                                    [(lam tl_98
                                                                    [(lam tl_99
                                                                    [(lam tl_100
                                                                    [(lam tl_101
                                                                    [(lam tl_102
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_84
                                                                    [check_sig_84
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HTLC_DATUM]]]])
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
                                                                    (lam sigs_82
                                                                    (lam pkh_83
                                                                    [(lam empty_86
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_86
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_88
                                                                    [(lam match_90
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_90
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_92
                                                                    [self
                                                                    rest_92
                                                                    pkh_83])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_82]])]))
                                                                    [(builtin equalsData)
                                                                    sig_88
                                                                    pkh_83]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_82]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_82]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_97]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_96]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_95]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_94]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_112]])
                                                                  [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]])]))
                                                         [(builtin sha2_256)
                                                           carg_uw_71]])
                                                      [(builtin unBData)
                                                        [(force
                                                           (builtin headList))
                                                          [(force
                                                             (builtin tailList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                HTLC_REDEEMER]]]]]])
                                                  (delay
                                                    (force
                                                      [(force
                                                         (builtin ifThenElse))
                                                        [(lam cc_unwrapped_69
                                                           [(builtin equalsByteString)
                                                             cc_unwrapped_69
                                                             (con bytestring #524546554e44)])
                                                          [(builtin unBData)
                                                            [(force
                                                               (builtin headList))
                                                              [(force
                                                                 (force
                                                                   (builtin sndPair)))
                                                                [(builtin unConstrData)
                                                                  HTLC_REDEEMER]]]]]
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HTLC_DATUM]]]]])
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
                                                                    SCRIPT_CONTEXT]])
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
                                                                    HTLC_DATUM]]]]]]]])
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
                                                        (delay (error))]))])])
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