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
                                            [(lam ignore_177
                                               [(lam WS_NEXT_CLAIM_TIME
                                                  [(lam time_ctx_pair
                                                     [(lam time_ctx_fields
                                                        [(lam tl_55
                                                           [(lam tl_56
                                                              [(lam tl_57
                                                                 [(lam tl_58
                                                                    [(lam tl_59
                                                                    [(lam tl_60
                                                                    [(lam tl_61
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
                                                                    [(lam time_valid_44
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_44
                                                                    (delay
                                                                    [(lam WS_PAID_AMOUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_172_int_175
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID_AMOUNT
                                                                    y_172_int_175])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    FAUCET_DATUM]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_84
                                                                    [(lam vpp_name_b_85
                                                                    [(lam pair_168
                                                                    [(lam txfields_162
                                                                    [(lam tl_163
                                                                    [(lam tl_164
                                                                    [(lam vpp_outs_d_76
                                                                    [(lam vpp_outs_l_77
                                                                    [(lam vpp_walker_78
                                                                    [vpp_walker_78
                                                                    vpp_outs_l_77
                                                                    (con integer 0)])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam vpp_self_79
                                                                    (lam vpp_lst_80
                                                                    (lam vpp_acc_81
                                                                    [(lam vpp_empty_100
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_100
                                                                    (delay
                                                                    vpp_acc_81)
                                                                    (delay
                                                                    [(lam vpp_head_86
                                                                    [(lam pair_157
                                                                    [(lam vpp_oflds_87
                                                                    [(lam vpp_addr_88
                                                                    [(lam pair_153
                                                                    [(lam vpp_aflds_89
                                                                    [(lam vpp_cred_90
                                                                    [(lam vpp_cpair_91
                                                                    [(lam vpp_ctag_92
                                                                    [(lam vpp_ispk_101
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_101
                                                                    (delay
                                                                    [(lam vpp_cflds_93
                                                                    [(lam vpp_apkh_94
                                                                    [(lam vpp_match_102
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_102
                                                                    (delay
                                                                    [(lam tl_143
                                                                    [(lam vpp_val_95
                                                                    [(lam vpp_outer_96
                                                                    [(lam vpp_amt_97
                                                                    [(lam vpp_acc1_98
                                                                    [(lam vpp_tail_99
                                                                    [vpp_self_79
                                                                    vpp_tail_99
                                                                    vpp_acc1_98])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_80]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_81
                                                                    vpp_amt_97]])
                                                                    [(lam lookup_fn_129
                                                                    [lookup_fn_129
                                                                    vpp_outer_96])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_130
                                                                    [(lam lookup_empty_131
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_131
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_132
                                                                    [(lam lookup_key_133
                                                                    [(lam lookup_match_134
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_134
                                                                    (delay
                                                                    [(lam voa_inner_m_110
                                                                    [(lam voa_inner_p_111
                                                                    [(lam lookup_fn_115
                                                                    [lookup_fn_115
                                                                    voa_inner_p_111])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_116
                                                                    [(lam lookup_empty_117
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_117
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_118
                                                                    [(lam lookup_key_119
                                                                    [(lam lookup_match_120
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_120
                                                                    (delay
                                                                    [(lam voa_amount_d_112
                                                                    [(builtin unIData)
                                                                    voa_amount_d_112])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_118]])
                                                                    (delay
                                                                    [(lam lookup_tail_121
                                                                    [lookup_self
                                                                    lookup_tail_121])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_116]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_119
                                                                    vpp_name_b_85]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_118]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_116]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_116]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_110]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_132]])
                                                                    (delay
                                                                    [(lam lookup_tail_135
                                                                    [lookup_self
                                                                    lookup_tail_135])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_130]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_133
                                                                    vpp_policy_b_84]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_132]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_130]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_130]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_95]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_143]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_87]])
                                                                    (delay
                                                                    [(lam vpp_tail_99
                                                                    [vpp_self_79
                                                                    vpp_tail_99
                                                                    vpp_acc_81])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_80]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_94
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    FAUCET_REDEEMER]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_93]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_91]])
                                                                    (delay
                                                                    [(lam vpp_tail_99
                                                                    [vpp_self_79
                                                                    vpp_tail_99
                                                                    vpp_acc_81])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_80]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_92
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_91]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_90]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_89]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_153]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_88]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_87]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_157]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_86]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_80]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_80]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_76]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_164]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_163]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_162]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_168]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_NEXT_CLAIM_TIME
                                                                    time_range_start]])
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
                                                                  tl_56]])
                                                             [(force
                                                                (builtin tailList))
                                                               tl_55]])
                                                          [(force
                                                             (builtin tailList))
                                                            time_ctx_fields]])
                                                       [(force
                                                          (force
                                                            (builtin sndPair)))
                                                         time_ctx_pair]])
                                                    [(builtin unConstrData)
                                                      SCRIPT_CONTEXT]])
                                                 [(lam x_35_int_38
                                                    [(lam y_36_int_39
                                                       [(builtin addInteger)
                                                         x_35_int_38
                                                         y_36_int_39])
                                                      [(builtin unIData)
                                                        [(force
                                                           (builtin headList))
                                                          [(force
                                                             (builtin tailList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                FAUCET_DATUM]]]]]])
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
                                                               FAUCET_DATUM]]]]]]]])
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