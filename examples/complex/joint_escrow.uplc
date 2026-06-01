(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam ESCROW_CONTEXT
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
                                                [(lam cc_unwrapped_355
                                                   [(builtin equalsInteger)
                                                     cc_unwrapped_355
                                                     (con integer 0)])
                                                  [(builtin unIData)
                                                    [(force (builtin headList))
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        [(builtin unConstrData)
                                                          ESCROW_REDEEMER]]]]]
                                                (delay
                                                  [(lam ignore_173
                                                     [(lam ignore_172
                                                        [(lam WS_PAID
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam y_167_int_170
                                                                  [(builtin lessThanInteger)
                                                                    WS_PAID
                                                                    y_167_int_170])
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
                                                                    ESCROW_DATUM]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (con unit ()))]))
                                                          [(lam vpp_policy_b_79
                                                             [(lam vpp_name_b_80
                                                                [(lam pair_163
                                                                   [(lam txfields_157
                                                                    [(lam tl_158
                                                                    [(lam tl_159
                                                                    [(lam vpp_outs_d_71
                                                                    [(lam vpp_outs_l_72
                                                                    [(lam vpp_walker_73
                                                                    [vpp_walker_73
                                                                    vpp_outs_l_72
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
                                                                    (lam vpp_self_74
                                                                    (lam vpp_lst_75
                                                                    (lam vpp_acc_76
                                                                    [(lam vpp_empty_95
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_95
                                                                    (delay
                                                                    vpp_acc_76)
                                                                    (delay
                                                                    [(lam vpp_head_81
                                                                    [(lam pair_152
                                                                    [(lam vpp_oflds_82
                                                                    [(lam vpp_addr_83
                                                                    [(lam pair_148
                                                                    [(lam vpp_aflds_84
                                                                    [(lam vpp_cred_85
                                                                    [(lam vpp_cpair_86
                                                                    [(lam vpp_ctag_87
                                                                    [(lam vpp_ispk_96
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_96
                                                                    (delay
                                                                    [(lam vpp_cflds_88
                                                                    [(lam vpp_apkh_89
                                                                    [(lam vpp_match_97
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_97
                                                                    (delay
                                                                    [(lam tl_138
                                                                    [(lam vpp_val_90
                                                                    [(lam vpp_outer_91
                                                                    [(lam vpp_amt_92
                                                                    [(lam vpp_acc1_93
                                                                    [(lam vpp_tail_94
                                                                    [vpp_self_74
                                                                    vpp_tail_94
                                                                    vpp_acc1_93])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_75]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_76
                                                                    vpp_amt_92]])
                                                                    [(lam lookup_fn_124
                                                                    [lookup_fn_124
                                                                    vpp_outer_91])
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
                                                                    (lam lookup_lst_125
                                                                    [(lam lookup_empty_126
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_126
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_127
                                                                    [(lam lookup_key_128
                                                                    [(lam lookup_match_129
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_129
                                                                    (delay
                                                                    [(lam voa_inner_m_105
                                                                    [(lam voa_inner_p_106
                                                                    [(lam lookup_fn_110
                                                                    [lookup_fn_110
                                                                    voa_inner_p_106])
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
                                                                    (lam lookup_lst_111
                                                                    [(lam lookup_empty_112
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_112
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_113
                                                                    [(lam lookup_key_114
                                                                    [(lam lookup_match_115
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_115
                                                                    (delay
                                                                    [(lam voa_amount_d_107
                                                                    [(builtin unIData)
                                                                    voa_amount_d_107])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_113]])
                                                                    (delay
                                                                    [(lam lookup_tail_116
                                                                    [lookup_self
                                                                    lookup_tail_116])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_111]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_114
                                                                    vpp_name_b_80]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_113]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_111]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_111]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_105]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_127]])
                                                                    (delay
                                                                    [(lam lookup_tail_130
                                                                    [lookup_self
                                                                    lookup_tail_130])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_125]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_128
                                                                    vpp_policy_b_79]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_127]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_125]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_125]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_90]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_138]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_82]])
                                                                    (delay
                                                                    [(lam vpp_tail_94
                                                                    [vpp_self_74
                                                                    vpp_tail_94
                                                                    vpp_acc_76])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_75]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_89
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_88]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_86]])
                                                                    (delay
                                                                    [(lam vpp_tail_94
                                                                    [vpp_self_74
                                                                    vpp_tail_94
                                                                    vpp_acc_76])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_75]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_87
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_86]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_85]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_84]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_148]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_83]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_82]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_152]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_81]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_75]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_75]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_71]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_159]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_158]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_157]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_163]])
                                                                  [(builtin unConstrData)
                                                                    ESCROW_CONTEXT]])
                                                               [(builtin bData)
                                                                 (con bytestring #)]])
                                                            [(builtin bData)
                                                              (con bytestring #)]]])
                                                       [(lam pair_64
                                                          [(lam txfields_46
                                                             [(lam tl_47
                                                                [(lam tl_48
                                                                   [(lam tl_49
                                                                    [(lam tl_50
                                                                    [(lam tl_51
                                                                    [(lam tl_52
                                                                    [(lam tl_53
                                                                    [(lam tl_54
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_36
                                                                    [check_sig_36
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
                                                                    (lam sigs_34
                                                                    (lam pkh_35
                                                                    [(lam empty_38
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_38
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_40
                                                                    [(lam match_42
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_42
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_44
                                                                    [self
                                                                    rest_44
                                                                    pkh_35])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_34]])]))
                                                                    [(builtin equalsData)
                                                                    sig_40
                                                                    pkh_35]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_34]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_34]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_48]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    tl_47]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 txfields_46]])
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              pair_64]])
                                                         [(builtin unConstrData)
                                                           ESCROW_CONTEXT]]])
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
                                                        ESCROW_CONTEXT]]])
                                                (delay
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_350
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_350
                                                           (con integer 1)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                ESCROW_REDEEMER]]]]]
                                                      (delay
                                                        [(lam WS_NOW
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam y_203_int_206
                                                                  [(builtin lessThanInteger)
                                                                    WS_NOW
                                                                    y_203_int_206])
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
                                                                    ESCROW_DATUM]]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 [(lam ignore_346
                                                                    [(lam WS_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_341_int_344
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID
                                                                    y_341_int_344])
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
                                                                    ESCROW_DATUM]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_253
                                                                    [(lam vpp_name_b_254
                                                                    [(lam pair_337
                                                                    [(lam txfields_331
                                                                    [(lam tl_332
                                                                    [(lam tl_333
                                                                    [(lam vpp_outs_d_245
                                                                    [(lam vpp_outs_l_246
                                                                    [(lam vpp_walker_247
                                                                    [vpp_walker_247
                                                                    vpp_outs_l_246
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
                                                                    (lam vpp_self_248
                                                                    (lam vpp_lst_249
                                                                    (lam vpp_acc_250
                                                                    [(lam vpp_empty_269
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_269
                                                                    (delay
                                                                    vpp_acc_250)
                                                                    (delay
                                                                    [(lam vpp_head_255
                                                                    [(lam pair_326
                                                                    [(lam vpp_oflds_256
                                                                    [(lam vpp_addr_257
                                                                    [(lam pair_322
                                                                    [(lam vpp_aflds_258
                                                                    [(lam vpp_cred_259
                                                                    [(lam vpp_cpair_260
                                                                    [(lam vpp_ctag_261
                                                                    [(lam vpp_ispk_270
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_270
                                                                    (delay
                                                                    [(lam vpp_cflds_262
                                                                    [(lam vpp_apkh_263
                                                                    [(lam vpp_match_271
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_271
                                                                    (delay
                                                                    [(lam tl_312
                                                                    [(lam vpp_val_264
                                                                    [(lam vpp_outer_265
                                                                    [(lam vpp_amt_266
                                                                    [(lam vpp_acc1_267
                                                                    [(lam vpp_tail_268
                                                                    [vpp_self_248
                                                                    vpp_tail_268
                                                                    vpp_acc1_267])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_249]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_250
                                                                    vpp_amt_266]])
                                                                    [(lam lookup_fn_298
                                                                    [lookup_fn_298
                                                                    vpp_outer_265])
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
                                                                    (lam lookup_lst_299
                                                                    [(lam lookup_empty_300
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_300
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_301
                                                                    [(lam lookup_key_302
                                                                    [(lam lookup_match_303
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_303
                                                                    (delay
                                                                    [(lam voa_inner_m_279
                                                                    [(lam voa_inner_p_280
                                                                    [(lam lookup_fn_284
                                                                    [lookup_fn_284
                                                                    voa_inner_p_280])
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
                                                                    (lam lookup_lst_285
                                                                    [(lam lookup_empty_286
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_286
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_287
                                                                    [(lam lookup_key_288
                                                                    [(lam lookup_match_289
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_289
                                                                    (delay
                                                                    [(lam voa_amount_d_281
                                                                    [(builtin unIData)
                                                                    voa_amount_d_281])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_287]])
                                                                    (delay
                                                                    [(lam lookup_tail_290
                                                                    [lookup_self
                                                                    lookup_tail_290])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_285]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_288
                                                                    vpp_name_b_254]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_287]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_285]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_285]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_279]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_301]])
                                                                    (delay
                                                                    [(lam lookup_tail_304
                                                                    [lookup_self
                                                                    lookup_tail_304])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_299]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_302
                                                                    vpp_policy_b_253]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_301]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_299]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_299]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_264]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_312]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_256]])
                                                                    (delay
                                                                    [(lam vpp_tail_268
                                                                    [vpp_self_248
                                                                    vpp_tail_268
                                                                    vpp_acc_250])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_249]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_263
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_262]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_260]])
                                                                    (delay
                                                                    [(lam vpp_tail_268
                                                                    [vpp_self_248
                                                                    vpp_tail_268
                                                                    vpp_acc_250])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_249]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_261
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_260]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_259]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_258]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_322]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_257]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_256]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_326]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_249]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_249]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_245]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_333]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_332]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_331]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_337]])
                                                                    [(builtin unConstrData)
                                                                    ESCROW_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                   [(lam pair_238
                                                                    [(lam txfields_220
                                                                    [(lam tl_221
                                                                    [(lam tl_222
                                                                    [(lam tl_223
                                                                    [(lam tl_224
                                                                    [(lam tl_225
                                                                    [(lam tl_226
                                                                    [(lam tl_227
                                                                    [(lam tl_228
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_210
                                                                    [check_sig_210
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
                                                                    (lam sigs_208
                                                                    (lam pkh_209
                                                                    [(lam empty_212
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_212
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_214
                                                                    [(lam match_216
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_216
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_218
                                                                    [self
                                                                    rest_218
                                                                    pkh_209])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_208]])]))
                                                                    [(builtin equalsData)
                                                                    sig_214
                                                                    pkh_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_208]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_208]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_228]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_227]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_226]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_225]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_224]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_223]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_222]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_221]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_220]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_238]])
                                                                    [(builtin unConstrData)
                                                                    ESCROW_CONTEXT]]])]))
                                                          [(lam vf_ctx_pair
                                                             [(lam vf_ctx_fields
                                                                [(lam tl_185
                                                                   [(lam tl_186
                                                                    [(lam tl_187
                                                                    [(lam tl_188
                                                                    [(lam tl_189
                                                                    [(lam tl_190
                                                                    [(lam tl_191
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
                                                                    tl_191]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_190]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_189]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_188]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_187]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_186]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_185]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 vf_ctx_pair]])
                                                            [(builtin unConstrData)
                                                              ESCROW_CONTEXT]]])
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