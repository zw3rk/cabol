(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam HTLC_CONTEXT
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
                                            (force
                                              [(force (builtin ifThenElse))
                                                [(lam cc_unwrapped_158
                                                   [(builtin equalsInteger)
                                                     cc_unwrapped_158
                                                     (con integer 0)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          HTLC_REDEEMER]]]]]
                                                (delay
                                                  [(lam ignore_81
                                                     [(lam WS_COMPUTED_HASH
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam y_39_bs_42
                                                               [(lam eq_result_43
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_43
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin equalsByteString)
                                                                   WS_COMPUTED_HASH
                                                                   y_39_bs_42]])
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
                                                              [(lam WS_NOW
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_75_int_78
                                                                    [(lam lt_result_79
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_79
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_NOW
                                                                    y_75_int_78]])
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
                                                                    HTLC_DATUM]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                [(lam vt_ctx_pair
                                                                   [(lam vt_ctx_fields
                                                                    [(lam tl_57
                                                                    [(lam tl_58
                                                                    [(lam tl_59
                                                                    [(lam tl_60
                                                                    [(lam tl_61
                                                                    [(lam tl_62
                                                                    [(lam tl_63
                                                                    [(lam vt_vr_data
                                                                    [(lam vt_vr_pair
                                                                    [(lam vt_vr_fields
                                                                    [(lam vt_ub_tail
                                                                    [(lam vt_ub_data
                                                                    [(lam vt_ub_pair
                                                                    [(lam vt_ub_fields
                                                                    [(lam vt_ext_data
                                                                    [(lam vt_ext_pair
                                                                    [(lam vt_ext_fields
                                                                    [(lam vt_val_data
                                                                    [(builtin unIData)
                                                                    vt_val_data])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vt_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vt_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    vt_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_58]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_57]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vt_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ctx_pair]])
                                                                  [(builtin unConstrData)
                                                                    HTLC_CONTEXT]]])]))
                                                       [(lam fnarg_uw_34
                                                          [(builtin sha2_256)
                                                            fnarg_uw_34])
                                                         [(builtin unBData)
                                                           [(force
                                                              (builtin headList))
                                                             [(force
                                                                (builtin tailList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   HTLC_REDEEMER]]]]]]])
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
                                                            (force
                                                              (builtin sndPair)))
                                                           pair_31]])
                                                      [(builtin unConstrData)
                                                        HTLC_CONTEXT]]])
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_153
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_153
                                                           (con integer 1)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                HTLC_REDEEMER]]]]]
                                                      (delay
                                                        [(lam ignore_149
                                                           [(lam WS_NOW
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam y_144_int_147
                                                                    [(builtin lessThanInteger)
                                                                    WS_NOW
                                                                    y_144_int_147])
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
                                                                    HTLC_DATUM]]]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (con unit ()))]))
                                                             [(lam vf_ctx_pair
                                                                [(lam vf_ctx_fields
                                                                   [(lam tl_126
                                                                    [(lam tl_127
                                                                    [(lam tl_128
                                                                    [(lam tl_129
                                                                    [(lam tl_130
                                                                    [(lam tl_131
                                                                    [(lam tl_132
                                                                    [(lam vf_vr_data
                                                                    [(lam vf_vr_pair
                                                                    [(lam vf_vr_fields
                                                                    [(lam vf_lb_data
                                                                    [(lam vf_lb_pair
                                                                    [(lam vf_lb_fields
                                                                    [(lam vf_ext_data
                                                                    [(lam vf_ext_pair
                                                                    [(lam vf_ext_fields
                                                                    [(lam vf_val_data
                                                                    [(builtin unIData)
                                                                    vf_val_data])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vf_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    vf_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_132]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_131]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_130]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_129]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_128]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_127]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_126]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                               [(builtin unConstrData)
                                                                 HTLC_CONTEXT]]])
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
                                                              HTLC_CONTEXT]]])
                                                      (delay (error))]))]))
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