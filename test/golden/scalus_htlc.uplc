(program 1.0.0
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
                                            [(lam ignore_112 (con unit ()))
                                              [(lam case_scrut1
                                                 (force
                                                   [(force
                                                      (builtin ifThenElse))
                                                     [(builtin equalsByteString)
                                                       case_scrut1
                                                       (con bytestring #434c41494d)]
                                                     (delay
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    HTLC_DATUM]]]]]]]
                                                                 (delay
                                                                   (error))
                                                                 (delay
                                                                   [(lam pair_42
                                                                    [(lam txfields_24
                                                                    [(lam tl_25
                                                                    [(lam tl_26
                                                                    [(lam tl_27
                                                                    [(lam tl_28
                                                                    [(lam tl_29
                                                                    [(lam tl_30
                                                                    [(lam tl_31
                                                                    [(lam tl_32
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_14
                                                                    [check_sig_14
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
                                                                    (lam sigs_12
                                                                    (lam pkh_13
                                                                    [(lam empty_16
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_16
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_18
                                                                    [(lam match_20
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_20
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_22
                                                                    [self
                                                                    rest_22
                                                                    pkh_13])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_12]])]))
                                                                    [(builtin equalsData)
                                                                    sig_18
                                                                    pkh_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_12]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_12]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_32]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_31]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_30]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_29]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    txfields_24]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_42]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]])]))
                                                            [(builtin sha2_256)
                                                              carg_uw_1]])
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
                                                           [(builtin equalsByteString)
                                                             case_scrut1
                                                             (con bytestring #524546554e44)]
                                                           (delay
                                                             [(lam time_ctx_pair
                                                                [(lam time_ctx_fields
                                                                   [(lam tl_60
                                                                    [(lam tl_61
                                                                    [(lam tl_62
                                                                    [(lam tl_63
                                                                    [(lam tl_64
                                                                    [(lam tl_65
                                                                    [(lam tl_66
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
                                                                    [(lam deadline_45_int_46
                                                                    [(lam time_valid_48
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_48
                                                                    (delay
                                                                    [(lam pair_107
                                                                    [(lam txfields_89
                                                                    [(lam tl_90
                                                                    [(lam tl_91
                                                                    [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam tl_94
                                                                    [(lam tl_95
                                                                    [(lam tl_96
                                                                    [(lam tl_97
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_79
                                                                    [check_sig_79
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
                                                                    (lam sigs_77
                                                                    (lam pkh_78
                                                                    [(lam empty_81
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_81
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_83
                                                                    [(lam match_85
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_85
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_87
                                                                    [self
                                                                    rest_87
                                                                    pkh_78])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_77]])]))
                                                                    [(builtin equalsData)
                                                                    sig_83
                                                                    pkh_78]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_77]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_77]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_97]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_96]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_95]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    txfields_89]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_107]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_45_int_46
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
                                                                    tl_66]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_65]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_64]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_63]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_62]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_61]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_60]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                               [(builtin unConstrData)
                                                                 SCRIPT_CONTEXT]])
                                                           (delay (error))]))]))
                                                [(builtin unBData)
                                                  [(force (builtin headList))
                                                    [(force
                                                       (force
                                                         (builtin sndPair)))
                                                      [(builtin unConstrData)
                                                        HTLC_REDEEMER]]]]]])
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