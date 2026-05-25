(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SCRIPT_CONTEXT
           [(lam v3_ctx_tail1
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_si_pair
                       [(lam v3_si_fields
                          [(lam v3_si_tail
                             [(lam v3_maybeDatum
                                [(lam v3_md_pair
                                   [(lam v3_md_fields
                                      [(lam VESTING_DATUM
                                         [(lam ignore_171
                                            [(lam time_ctx_pair
                                               [(lam time_ctx_fields
                                                  [(lam tl_49
                                                     [(lam tl_50
                                                        [(lam tl_51
                                                           [(lam tl_52
                                                              [(lam tl_53
                                                                 [(lam tl_54
                                                                    [(lam tl_55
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
                                                                    [(lam deadline_34_int_35
                                                                    [(lam time_valid_37
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_37
                                                                    (delay
                                                                    [(lam WS_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_166_int_169
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID
                                                                    y_166_int_169])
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
                                                                    VESTING_DATUM]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_78
                                                                    [(lam vpp_name_b_79
                                                                    [(lam pair_162
                                                                    [(lam txfields_156
                                                                    [(lam tl_157
                                                                    [(lam tl_158
                                                                    [(lam vpp_outs_d_70
                                                                    [(lam vpp_outs_l_71
                                                                    [(lam vpp_walker_72
                                                                    [vpp_walker_72
                                                                    vpp_outs_l_71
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
                                                                    (lam vpp_self_73
                                                                    (lam vpp_lst_74
                                                                    (lam vpp_acc_75
                                                                    [(lam vpp_empty_94
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_94
                                                                    (delay
                                                                    vpp_acc_75)
                                                                    (delay
                                                                    [(lam vpp_head_80
                                                                    [(lam pair_151
                                                                    [(lam vpp_oflds_81
                                                                    [(lam vpp_addr_82
                                                                    [(lam pair_147
                                                                    [(lam vpp_aflds_83
                                                                    [(lam vpp_cred_84
                                                                    [(lam vpp_cpair_85
                                                                    [(lam vpp_ctag_86
                                                                    [(lam vpp_ispk_95
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_95
                                                                    (delay
                                                                    [(lam vpp_cflds_87
                                                                    [(lam vpp_apkh_88
                                                                    [(lam vpp_match_96
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_96
                                                                    (delay
                                                                    [(lam tl_137
                                                                    [(lam vpp_val_89
                                                                    [(lam vpp_outer_90
                                                                    [(lam vpp_amt_91
                                                                    [(lam vpp_acc1_92
                                                                    [(lam vpp_tail_93
                                                                    [vpp_self_73
                                                                    vpp_tail_93
                                                                    vpp_acc1_92])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_74]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_75
                                                                    vpp_amt_91]])
                                                                    [(lam lookup_fn_123
                                                                    [lookup_fn_123
                                                                    vpp_outer_90])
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
                                                                    (lam lookup_lst_124
                                                                    [(lam lookup_empty_125
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_125
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_126
                                                                    [(lam lookup_key_127
                                                                    [(lam lookup_match_128
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_128
                                                                    (delay
                                                                    [(lam voa_inner_m_104
                                                                    [(lam voa_inner_p_105
                                                                    [(lam lookup_fn_109
                                                                    [lookup_fn_109
                                                                    voa_inner_p_105])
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
                                                                    (lam lookup_lst_110
                                                                    [(lam lookup_empty_111
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_111
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_112
                                                                    [(lam lookup_key_113
                                                                    [(lam lookup_match_114
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_114
                                                                    (delay
                                                                    [(lam voa_amount_d_106
                                                                    [(builtin unIData)
                                                                    voa_amount_d_106])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_112]])
                                                                    (delay
                                                                    [(lam lookup_tail_115
                                                                    [lookup_self
                                                                    lookup_tail_115])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_110]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_113
                                                                    vpp_name_b_79]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_112]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_110]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_110]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_104]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_126]])
                                                                    (delay
                                                                    [(lam lookup_tail_129
                                                                    [lookup_self
                                                                    lookup_tail_129])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_124]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_127
                                                                    vpp_policy_b_78]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_126]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_124]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_124]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_89]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_81]])
                                                                    (delay
                                                                    [(lam vpp_tail_93
                                                                    [vpp_self_73
                                                                    vpp_tail_93
                                                                    vpp_acc_75])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_74]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_88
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
                                                                    VESTING_DATUM]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_87]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_85]])
                                                                    (delay
                                                                    [(lam vpp_tail_93
                                                                    [vpp_self_73
                                                                    vpp_tail_93
                                                                    vpp_acc_75])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_74]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_86
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_85]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_84]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_83]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_147]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_82]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_81]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_151]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_80]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_74]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_74]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_70]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_158]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_157]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_162]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_34_int_35
                                                                    time_range_start]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    VESTING_DATUM]]]]]])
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
                                                                    tl_55]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_54]])
                                                                   [(force
                                                                    (builtin tailList))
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
                                                    [(force (builtin tailList))
                                                      time_ctx_fields]])
                                                 [(force
                                                    (force (builtin sndPair)))
                                                   time_ctx_pair]])
                                              [(builtin unConstrData)
                                                SCRIPT_CONTEXT]])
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
                                                                    VESTING_DATUM]]]])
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
                                                   [(force (builtin tailList))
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
             [(force (builtin tailList)) v3_ctx_fields]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))