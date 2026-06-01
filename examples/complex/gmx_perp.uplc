(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam PERP_CONTEXT
           [(lam v3_ctx_tail1
              [(lam PERP_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam PERP_DATUM
                                            [(lam ORACLE_SCRIPT
                                               [(lam WS_PRICE
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam gt_result_640
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             gt_result_640
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))]))
                                                        [(builtin lessThanInteger)
                                                          (con integer 0)
                                                          WS_PRICE]]
                                                      (delay (error))
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam x_641_int_645
                                                               [(lam gt_result_646
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_646
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin lessThanInteger)
                                                                   (con integer 0)
                                                                   x_641_int_645]])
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
                                                                    PERP_DATUM]]]]]]]]]
                                                            (delay (error))
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam x_648_int_652
                                                                    [(lam gt_result_653
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_653
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_648_int_652]])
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
                                                                    PERP_DATUM]]]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam or_left_667
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    or_left_667
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam x_661_int_665
                                                                    [(builtin lessThanInteger)
                                                                    x_661_int_665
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]])]))
                                                                    [(lam x_655_int_659
                                                                    [(builtin lessThanInteger)
                                                                    x_655_int_659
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
                                                                    PERP_DATUM]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_688
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_688
                                                                    (con integer 0)])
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
                                                                    PERP_DATUM]]]]]]]
                                                                    (delay
                                                                    [(lam WS_DELTA
                                                                    [(lam WS_PNL_SCALED
                                                                    [(lam WS_COLL_SCALED
                                                                    [(lam WS_EQUITY_SCALED
                                                                    [(lam WS_TOTAL_COLL
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_724
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_724
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_273
                                                                    [(lam WS_LHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_46
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_46
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LHS
                                                                    WS_EQUITY_SCALED]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_47_int_51
                                                                    [(builtin lessThanInteger)
                                                                    x_47_int_51
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_53_int_57
                                                                    [(builtin lessThanInteger)
                                                                    WS_TOTAL_COLL
                                                                    x_53_int_57])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAYOUT_HOUSE
                                                                    [(lam WS_TRADER_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_165_int_168
                                                                    [(builtin lessThanInteger)
                                                                    WS_TRADER_PAID
                                                                    y_165_int_168])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_HOUSE_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_HOUSE_PAID
                                                                    WS_PAYOUT_HOUSE]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_182
                                                                    [(lam vpp_name_b_183
                                                                    [(lam pair_266
                                                                    [(lam txfields_260
                                                                    [(lam tl_261
                                                                    [(lam tl_262
                                                                    [(lam vpp_outs_d_174
                                                                    [(lam vpp_outs_l_175
                                                                    [(lam vpp_walker_176
                                                                    [vpp_walker_176
                                                                    vpp_outs_l_175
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
                                                                    (lam vpp_self_177
                                                                    (lam vpp_lst_178
                                                                    (lam vpp_acc_179
                                                                    [(lam vpp_empty_198
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_198
                                                                    (delay
                                                                    vpp_acc_179)
                                                                    (delay
                                                                    [(lam vpp_head_184
                                                                    [(lam pair_255
                                                                    [(lam vpp_oflds_185
                                                                    [(lam vpp_addr_186
                                                                    [(lam pair_251
                                                                    [(lam vpp_aflds_187
                                                                    [(lam vpp_cred_188
                                                                    [(lam vpp_cpair_189
                                                                    [(lam vpp_ctag_190
                                                                    [(lam vpp_ispk_199
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_199
                                                                    (delay
                                                                    [(lam vpp_cflds_191
                                                                    [(lam vpp_apkh_192
                                                                    [(lam vpp_match_200
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_200
                                                                    (delay
                                                                    [(lam tl_241
                                                                    [(lam vpp_val_193
                                                                    [(lam vpp_outer_194
                                                                    [(lam vpp_amt_195
                                                                    [(lam vpp_acc1_196
                                                                    [(lam vpp_tail_197
                                                                    [vpp_self_177
                                                                    vpp_tail_197
                                                                    vpp_acc1_196])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_178]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_179
                                                                    vpp_amt_195]])
                                                                    [(lam lookup_fn_227
                                                                    [lookup_fn_227
                                                                    vpp_outer_194])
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
                                                                    (lam lookup_lst_228
                                                                    [(lam lookup_empty_229
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_229
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_230
                                                                    [(lam lookup_key_231
                                                                    [(lam lookup_match_232
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_232
                                                                    (delay
                                                                    [(lam voa_inner_m_208
                                                                    [(lam voa_inner_p_209
                                                                    [(lam lookup_fn_213
                                                                    [lookup_fn_213
                                                                    voa_inner_p_209])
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
                                                                    (lam lookup_lst_214
                                                                    [(lam lookup_empty_215
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_215
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_216
                                                                    [(lam lookup_key_217
                                                                    [(lam lookup_match_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_218
                                                                    (delay
                                                                    [(lam voa_amount_d_210
                                                                    [(builtin unIData)
                                                                    voa_amount_d_210])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_216]])
                                                                    (delay
                                                                    [(lam lookup_tail_219
                                                                    [lookup_self
                                                                    lookup_tail_219])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_214]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_217
                                                                    vpp_name_b_183]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_216]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_214]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_214]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_230]])
                                                                    (delay
                                                                    [(lam lookup_tail_233
                                                                    [lookup_self
                                                                    lookup_tail_233])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_228]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_231
                                                                    vpp_policy_b_182]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_230]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_228]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_228]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_241]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_185]])
                                                                    (delay
                                                                    [(lam vpp_tail_197
                                                                    [vpp_self_177
                                                                    vpp_tail_197
                                                                    vpp_acc_179])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_178]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_192
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_191]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_189]])
                                                                    (delay
                                                                    [(lam vpp_tail_197
                                                                    [vpp_self_177
                                                                    vpp_tail_197
                                                                    vpp_acc_179])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_178]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_190
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_189]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_188]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_187]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_251]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_186]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_185]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_255]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_184]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_178]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_178]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_174]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_262]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_261]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_260]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_266]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam vpp_policy_b_77
                                                                    [(lam vpp_name_b_78
                                                                    [(lam pair_161
                                                                    [(lam txfields_155
                                                                    [(lam tl_156
                                                                    [(lam tl_157
                                                                    [(lam vpp_outs_d_69
                                                                    [(lam vpp_outs_l_70
                                                                    [(lam vpp_walker_71
                                                                    [vpp_walker_71
                                                                    vpp_outs_l_70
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
                                                                    (lam vpp_self_72
                                                                    (lam vpp_lst_73
                                                                    (lam vpp_acc_74
                                                                    [(lam vpp_empty_93
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_93
                                                                    (delay
                                                                    vpp_acc_74)
                                                                    (delay
                                                                    [(lam vpp_head_79
                                                                    [(lam pair_150
                                                                    [(lam vpp_oflds_80
                                                                    [(lam vpp_addr_81
                                                                    [(lam pair_146
                                                                    [(lam vpp_aflds_82
                                                                    [(lam vpp_cred_83
                                                                    [(lam vpp_cpair_84
                                                                    [(lam vpp_ctag_85
                                                                    [(lam vpp_ispk_94
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_94
                                                                    (delay
                                                                    [(lam vpp_cflds_86
                                                                    [(lam vpp_apkh_87
                                                                    [(lam vpp_match_95
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_95
                                                                    (delay
                                                                    [(lam tl_136
                                                                    [(lam vpp_val_88
                                                                    [(lam vpp_outer_89
                                                                    [(lam vpp_amt_90
                                                                    [(lam vpp_acc1_91
                                                                    [(lam vpp_tail_92
                                                                    [vpp_self_72
                                                                    vpp_tail_92
                                                                    vpp_acc1_91])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_73]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_74
                                                                    vpp_amt_90]])
                                                                    [(lam lookup_fn_122
                                                                    [lookup_fn_122
                                                                    vpp_outer_89])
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
                                                                    (lam lookup_lst_123
                                                                    [(lam lookup_empty_124
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_124
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_125
                                                                    [(lam lookup_key_126
                                                                    [(lam lookup_match_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_127
                                                                    (delay
                                                                    [(lam voa_inner_m_103
                                                                    [(lam voa_inner_p_104
                                                                    [(lam lookup_fn_108
                                                                    [lookup_fn_108
                                                                    voa_inner_p_104])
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
                                                                    (lam lookup_lst_109
                                                                    [(lam lookup_empty_110
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_110
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_111
                                                                    [(lam lookup_key_112
                                                                    [(lam lookup_match_113
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_113
                                                                    (delay
                                                                    [(lam voa_amount_d_105
                                                                    [(builtin unIData)
                                                                    voa_amount_d_105])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_111]])
                                                                    (delay
                                                                    [(lam lookup_tail_114
                                                                    [lookup_self
                                                                    lookup_tail_114])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_109]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_112
                                                                    vpp_name_b_78]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_111]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_109]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_109]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_103]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_125]])
                                                                    (delay
                                                                    [(lam lookup_tail_128
                                                                    [lookup_self
                                                                    lookup_tail_128])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_123]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_126
                                                                    vpp_policy_b_77]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_125]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_123]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_123]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_88]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_80]])
                                                                    (delay
                                                                    [(lam vpp_tail_92
                                                                    [vpp_self_72
                                                                    vpp_tail_92
                                                                    vpp_acc_74])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_73]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_87
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_86]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_84]])
                                                                    (delay
                                                                    [(lam vpp_tail_92
                                                                    [vpp_self_72
                                                                    vpp_tail_92
                                                                    vpp_acc_74])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_73]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_85
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_84]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_83]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_82]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_146]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_81]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_80]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_150]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_79]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_73]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_73]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_69]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_157]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_156]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_155]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_161]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    [(lam y_61_int_63
                                                                    [(builtin subtractInteger)
                                                                    WS_TOTAL_COLL
                                                                    y_61_int_63])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]])]))]))]))
                                                                    [(lam x_35_int_38
                                                                    [(lam y_36_int_39
                                                                    [(builtin multiplyInteger)
                                                                    x_35_int_38
                                                                    y_36_int_39])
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
                                                                    PERP_DATUM]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]])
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
                                                                    PERP_DATUM]]]])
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
                                                                    PERP_CONTEXT]]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_719
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_719
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_557
                                                                    [(lam WS_MARGIN_LHS
                                                                    [(lam WS_MARGIN_RHS_1
                                                                    [(lam WS_MARGIN_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam lt_result_329
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_329
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_MARGIN_LHS
                                                                    WS_MARGIN_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam or_left_342
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    or_left_342
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam x_336_int_340
                                                                    [(builtin lessThanInteger)
                                                                    WS_TOTAL_COLL
                                                                    x_336_int_340])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]])]))
                                                                    [(lam x_330_int_334
                                                                    [(builtin lessThanInteger)
                                                                    x_330_int_334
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAYOUT_HOUSE
                                                                    [(lam WS_LIQUIDATOR_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_449_int_452
                                                                    [(builtin lessThanInteger)
                                                                    WS_LIQUIDATOR_PAID
                                                                    y_449_int_452])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_HOUSE_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_HOUSE_PAID
                                                                    WS_PAYOUT_HOUSE]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_466
                                                                    [(lam vpp_name_b_467
                                                                    [(lam pair_550
                                                                    [(lam txfields_544
                                                                    [(lam tl_545
                                                                    [(lam tl_546
                                                                    [(lam vpp_outs_d_458
                                                                    [(lam vpp_outs_l_459
                                                                    [(lam vpp_walker_460
                                                                    [vpp_walker_460
                                                                    vpp_outs_l_459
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
                                                                    (lam vpp_self_461
                                                                    (lam vpp_lst_462
                                                                    (lam vpp_acc_463
                                                                    [(lam vpp_empty_482
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_482
                                                                    (delay
                                                                    vpp_acc_463)
                                                                    (delay
                                                                    [(lam vpp_head_468
                                                                    [(lam pair_539
                                                                    [(lam vpp_oflds_469
                                                                    [(lam vpp_addr_470
                                                                    [(lam pair_535
                                                                    [(lam vpp_aflds_471
                                                                    [(lam vpp_cred_472
                                                                    [(lam vpp_cpair_473
                                                                    [(lam vpp_ctag_474
                                                                    [(lam vpp_ispk_483
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_483
                                                                    (delay
                                                                    [(lam vpp_cflds_475
                                                                    [(lam vpp_apkh_476
                                                                    [(lam vpp_match_484
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_484
                                                                    (delay
                                                                    [(lam tl_525
                                                                    [(lam vpp_val_477
                                                                    [(lam vpp_outer_478
                                                                    [(lam vpp_amt_479
                                                                    [(lam vpp_acc1_480
                                                                    [(lam vpp_tail_481
                                                                    [vpp_self_461
                                                                    vpp_tail_481
                                                                    vpp_acc1_480])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_462]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_463
                                                                    vpp_amt_479]])
                                                                    [(lam lookup_fn_511
                                                                    [lookup_fn_511
                                                                    vpp_outer_478])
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
                                                                    (lam lookup_lst_512
                                                                    [(lam lookup_empty_513
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_513
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_514
                                                                    [(lam lookup_key_515
                                                                    [(lam lookup_match_516
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_516
                                                                    (delay
                                                                    [(lam voa_inner_m_492
                                                                    [(lam voa_inner_p_493
                                                                    [(lam lookup_fn_497
                                                                    [lookup_fn_497
                                                                    voa_inner_p_493])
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
                                                                    (lam lookup_lst_498
                                                                    [(lam lookup_empty_499
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_499
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_500
                                                                    [(lam lookup_key_501
                                                                    [(lam lookup_match_502
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_502
                                                                    (delay
                                                                    [(lam voa_amount_d_494
                                                                    [(builtin unIData)
                                                                    voa_amount_d_494])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_500]])
                                                                    (delay
                                                                    [(lam lookup_tail_503
                                                                    [lookup_self
                                                                    lookup_tail_503])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_498]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_501
                                                                    vpp_name_b_467]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_500]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_498]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_498]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_492]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_514]])
                                                                    (delay
                                                                    [(lam lookup_tail_517
                                                                    [lookup_self
                                                                    lookup_tail_517])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_512]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_515
                                                                    vpp_policy_b_466]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_514]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_512]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_512]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_525]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_469]])
                                                                    (delay
                                                                    [(lam vpp_tail_481
                                                                    [vpp_self_461
                                                                    vpp_tail_481
                                                                    vpp_acc_463])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_462]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_476
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_475]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_473]])
                                                                    (delay
                                                                    [(lam vpp_tail_481
                                                                    [vpp_self_461
                                                                    vpp_tail_481
                                                                    vpp_acc_463])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_462]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_474
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_473]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_472]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_471]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_535]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_470]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_469]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_539]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_468]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_462]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_462]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_458]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_546]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_545]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_544]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_550]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam vpp_policy_b_361
                                                                    [(lam vpp_name_b_362
                                                                    [(lam pair_445
                                                                    [(lam txfields_439
                                                                    [(lam tl_440
                                                                    [(lam tl_441
                                                                    [(lam vpp_outs_d_353
                                                                    [(lam vpp_outs_l_354
                                                                    [(lam vpp_walker_355
                                                                    [vpp_walker_355
                                                                    vpp_outs_l_354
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
                                                                    (lam vpp_self_356
                                                                    (lam vpp_lst_357
                                                                    (lam vpp_acc_358
                                                                    [(lam vpp_empty_377
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_377
                                                                    (delay
                                                                    vpp_acc_358)
                                                                    (delay
                                                                    [(lam vpp_head_363
                                                                    [(lam pair_434
                                                                    [(lam vpp_oflds_364
                                                                    [(lam vpp_addr_365
                                                                    [(lam pair_430
                                                                    [(lam vpp_aflds_366
                                                                    [(lam vpp_cred_367
                                                                    [(lam vpp_cpair_368
                                                                    [(lam vpp_ctag_369
                                                                    [(lam vpp_ispk_378
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_378
                                                                    (delay
                                                                    [(lam vpp_cflds_370
                                                                    [(lam vpp_apkh_371
                                                                    [(lam vpp_match_379
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_379
                                                                    (delay
                                                                    [(lam tl_420
                                                                    [(lam vpp_val_372
                                                                    [(lam vpp_outer_373
                                                                    [(lam vpp_amt_374
                                                                    [(lam vpp_acc1_375
                                                                    [(lam vpp_tail_376
                                                                    [vpp_self_356
                                                                    vpp_tail_376
                                                                    vpp_acc1_375])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_357]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_358
                                                                    vpp_amt_374]])
                                                                    [(lam lookup_fn_406
                                                                    [lookup_fn_406
                                                                    vpp_outer_373])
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
                                                                    (lam lookup_lst_407
                                                                    [(lam lookup_empty_408
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_408
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_409
                                                                    [(lam lookup_key_410
                                                                    [(lam lookup_match_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_411
                                                                    (delay
                                                                    [(lam voa_inner_m_387
                                                                    [(lam voa_inner_p_388
                                                                    [(lam lookup_fn_392
                                                                    [lookup_fn_392
                                                                    voa_inner_p_388])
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
                                                                    (lam lookup_lst_393
                                                                    [(lam lookup_empty_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_394
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_395
                                                                    [(lam lookup_key_396
                                                                    [(lam lookup_match_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_397
                                                                    (delay
                                                                    [(lam voa_amount_d_389
                                                                    [(builtin unIData)
                                                                    voa_amount_d_389])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_395]])
                                                                    (delay
                                                                    [(lam lookup_tail_398
                                                                    [lookup_self
                                                                    lookup_tail_398])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_393]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_396
                                                                    vpp_name_b_362]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_393]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_393]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_387]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_409]])
                                                                    (delay
                                                                    [(lam lookup_tail_412
                                                                    [lookup_self
                                                                    lookup_tail_412])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_407]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_410
                                                                    vpp_policy_b_361]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_407]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_407]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_372]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_364]])
                                                                    (delay
                                                                    [(lam vpp_tail_376
                                                                    [vpp_self_356
                                                                    vpp_tail_376
                                                                    vpp_acc_358])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_357]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_371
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
                                                                    PERP_REDEEMER]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_370]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_368]])
                                                                    (delay
                                                                    [(lam vpp_tail_376
                                                                    [vpp_self_356
                                                                    vpp_tail_376
                                                                    vpp_acc_358])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_357]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_369
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_368]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_367]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_366]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_365]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_364]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_363]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_357]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_357]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_441]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_440]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_439]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_445]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    [(lam y_345_int_347
                                                                    [(builtin subtractInteger)
                                                                    WS_TOTAL_COLL
                                                                    y_345_int_347])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]]])]))]))
                                                                    [(lam y_321_int_323
                                                                    [(builtin multiplyInteger)
                                                                    WS_MARGIN_RHS_1
                                                                    y_321_int_323])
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
                                                                    PERP_DATUM]]]]]]]]]])
                                                                    [(lam x_312_int_315
                                                                    [(lam y_313_int_316
                                                                    [(builtin multiplyInteger)
                                                                    x_312_int_315
                                                                    y_313_int_316])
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
                                                                    PERP_DATUM]]]]]]]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]])
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 10000)
                                                                    WS_EQUITY_SCALED]])
                                                                    [(lam pair_304
                                                                    [(lam txfields_286
                                                                    [(lam tl_287
                                                                    [(lam tl_288
                                                                    [(lam tl_289
                                                                    [(lam tl_290
                                                                    [(lam tl_291
                                                                    [(lam tl_292
                                                                    [(lam tl_293
                                                                    [(lam tl_294
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_276
                                                                    [check_sig_276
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
                                                                    PERP_REDEEMER]]]]]])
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
                                                                    (lam sigs_274
                                                                    (lam pkh_275
                                                                    [(lam empty_278
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_278
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_280
                                                                    [(lam match_282
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_282
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_284
                                                                    [self
                                                                    rest_284
                                                                    pkh_275])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_274]])]))
                                                                    [(builtin equalsData)
                                                                    sig_280
                                                                    pkh_275]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_274]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_274]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_294]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_293]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_292]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_291]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_290]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_289]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_288]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_286]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_304]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(lam x_709_int_712
                                                                    [(lam y_710_int_713
                                                                    [(builtin addInteger)
                                                                    x_709_int_712
                                                                    y_710_int_713])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]])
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
                                                                    PERP_DATUM]]]]]]]]]]])
                                                                    [(builtin addInteger)
                                                                    WS_COLL_SCALED
                                                                    WS_PNL_SCALED]])
                                                                    [(lam x_697_int_700
                                                                    [(lam y_698_int_701
                                                                    [(builtin multiplyInteger)
                                                                    x_697_int_700
                                                                    y_698_int_701])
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
                                                                    PERP_DATUM]]]]]]]]])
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
                                                                    PERP_DATUM]]]]]]]]]]])
                                                                    [(lam x_691_int_694
                                                                    [(builtin multiplyInteger)
                                                                    x_691_int_694
                                                                    WS_DELTA])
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
                                                                    PERP_DATUM]]]]]]]]])
                                                                    [(lam y_681_int_683
                                                                    [(builtin subtractInteger)
                                                                    WS_PRICE
                                                                    y_681_int_683])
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
                                                                    PERP_DATUM]]]]]]]]]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_677
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_677
                                                                    (con integer 1)])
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
                                                                    PERP_DATUM]]]]]]]
                                                                    (delay
                                                                    [(lam WS_DELTA
                                                                    [(lam WS_PNL_SCALED
                                                                    [(lam WS_COLL_SCALED
                                                                    [(lam WS_EQUITY_SCALED
                                                                    [(lam WS_TOTAL_COLL
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_724
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_724
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_273
                                                                    [(lam WS_LHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_46
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_46
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LHS
                                                                    WS_EQUITY_SCALED]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_47_int_51
                                                                    [(builtin lessThanInteger)
                                                                    x_47_int_51
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_53_int_57
                                                                    [(builtin lessThanInteger)
                                                                    WS_TOTAL_COLL
                                                                    x_53_int_57])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAYOUT_HOUSE
                                                                    [(lam WS_TRADER_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_165_int_168
                                                                    [(builtin lessThanInteger)
                                                                    WS_TRADER_PAID
                                                                    y_165_int_168])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_HOUSE_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_HOUSE_PAID
                                                                    WS_PAYOUT_HOUSE]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_182
                                                                    [(lam vpp_name_b_183
                                                                    [(lam pair_266
                                                                    [(lam txfields_260
                                                                    [(lam tl_261
                                                                    [(lam tl_262
                                                                    [(lam vpp_outs_d_174
                                                                    [(lam vpp_outs_l_175
                                                                    [(lam vpp_walker_176
                                                                    [vpp_walker_176
                                                                    vpp_outs_l_175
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
                                                                    (lam vpp_self_177
                                                                    (lam vpp_lst_178
                                                                    (lam vpp_acc_179
                                                                    [(lam vpp_empty_198
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_198
                                                                    (delay
                                                                    vpp_acc_179)
                                                                    (delay
                                                                    [(lam vpp_head_184
                                                                    [(lam pair_255
                                                                    [(lam vpp_oflds_185
                                                                    [(lam vpp_addr_186
                                                                    [(lam pair_251
                                                                    [(lam vpp_aflds_187
                                                                    [(lam vpp_cred_188
                                                                    [(lam vpp_cpair_189
                                                                    [(lam vpp_ctag_190
                                                                    [(lam vpp_ispk_199
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_199
                                                                    (delay
                                                                    [(lam vpp_cflds_191
                                                                    [(lam vpp_apkh_192
                                                                    [(lam vpp_match_200
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_200
                                                                    (delay
                                                                    [(lam tl_241
                                                                    [(lam vpp_val_193
                                                                    [(lam vpp_outer_194
                                                                    [(lam vpp_amt_195
                                                                    [(lam vpp_acc1_196
                                                                    [(lam vpp_tail_197
                                                                    [vpp_self_177
                                                                    vpp_tail_197
                                                                    vpp_acc1_196])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_178]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_179
                                                                    vpp_amt_195]])
                                                                    [(lam lookup_fn_227
                                                                    [lookup_fn_227
                                                                    vpp_outer_194])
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
                                                                    (lam lookup_lst_228
                                                                    [(lam lookup_empty_229
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_229
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_230
                                                                    [(lam lookup_key_231
                                                                    [(lam lookup_match_232
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_232
                                                                    (delay
                                                                    [(lam voa_inner_m_208
                                                                    [(lam voa_inner_p_209
                                                                    [(lam lookup_fn_213
                                                                    [lookup_fn_213
                                                                    voa_inner_p_209])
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
                                                                    (lam lookup_lst_214
                                                                    [(lam lookup_empty_215
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_215
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_216
                                                                    [(lam lookup_key_217
                                                                    [(lam lookup_match_218
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_218
                                                                    (delay
                                                                    [(lam voa_amount_d_210
                                                                    [(builtin unIData)
                                                                    voa_amount_d_210])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_216]])
                                                                    (delay
                                                                    [(lam lookup_tail_219
                                                                    [lookup_self
                                                                    lookup_tail_219])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_214]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_217
                                                                    vpp_name_b_183]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_216]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_214]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_214]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_230]])
                                                                    (delay
                                                                    [(lam lookup_tail_233
                                                                    [lookup_self
                                                                    lookup_tail_233])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_228]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_231
                                                                    vpp_policy_b_182]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_230]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_228]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_228]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_241]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_185]])
                                                                    (delay
                                                                    [(lam vpp_tail_197
                                                                    [vpp_self_177
                                                                    vpp_tail_197
                                                                    vpp_acc_179])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_178]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_192
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_191]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_189]])
                                                                    (delay
                                                                    [(lam vpp_tail_197
                                                                    [vpp_self_177
                                                                    vpp_tail_197
                                                                    vpp_acc_179])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_178]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_190
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_189]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_188]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_187]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_251]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_186]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_185]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_255]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_184]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_178]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_178]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_174]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_262]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_261]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_260]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_266]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam vpp_policy_b_77
                                                                    [(lam vpp_name_b_78
                                                                    [(lam pair_161
                                                                    [(lam txfields_155
                                                                    [(lam tl_156
                                                                    [(lam tl_157
                                                                    [(lam vpp_outs_d_69
                                                                    [(lam vpp_outs_l_70
                                                                    [(lam vpp_walker_71
                                                                    [vpp_walker_71
                                                                    vpp_outs_l_70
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
                                                                    (lam vpp_self_72
                                                                    (lam vpp_lst_73
                                                                    (lam vpp_acc_74
                                                                    [(lam vpp_empty_93
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_93
                                                                    (delay
                                                                    vpp_acc_74)
                                                                    (delay
                                                                    [(lam vpp_head_79
                                                                    [(lam pair_150
                                                                    [(lam vpp_oflds_80
                                                                    [(lam vpp_addr_81
                                                                    [(lam pair_146
                                                                    [(lam vpp_aflds_82
                                                                    [(lam vpp_cred_83
                                                                    [(lam vpp_cpair_84
                                                                    [(lam vpp_ctag_85
                                                                    [(lam vpp_ispk_94
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_94
                                                                    (delay
                                                                    [(lam vpp_cflds_86
                                                                    [(lam vpp_apkh_87
                                                                    [(lam vpp_match_95
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_95
                                                                    (delay
                                                                    [(lam tl_136
                                                                    [(lam vpp_val_88
                                                                    [(lam vpp_outer_89
                                                                    [(lam vpp_amt_90
                                                                    [(lam vpp_acc1_91
                                                                    [(lam vpp_tail_92
                                                                    [vpp_self_72
                                                                    vpp_tail_92
                                                                    vpp_acc1_91])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_73]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_74
                                                                    vpp_amt_90]])
                                                                    [(lam lookup_fn_122
                                                                    [lookup_fn_122
                                                                    vpp_outer_89])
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
                                                                    (lam lookup_lst_123
                                                                    [(lam lookup_empty_124
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_124
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_125
                                                                    [(lam lookup_key_126
                                                                    [(lam lookup_match_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_127
                                                                    (delay
                                                                    [(lam voa_inner_m_103
                                                                    [(lam voa_inner_p_104
                                                                    [(lam lookup_fn_108
                                                                    [lookup_fn_108
                                                                    voa_inner_p_104])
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
                                                                    (lam lookup_lst_109
                                                                    [(lam lookup_empty_110
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_110
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_111
                                                                    [(lam lookup_key_112
                                                                    [(lam lookup_match_113
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_113
                                                                    (delay
                                                                    [(lam voa_amount_d_105
                                                                    [(builtin unIData)
                                                                    voa_amount_d_105])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_111]])
                                                                    (delay
                                                                    [(lam lookup_tail_114
                                                                    [lookup_self
                                                                    lookup_tail_114])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_109]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_112
                                                                    vpp_name_b_78]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_111]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_109]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_109]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_103]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_125]])
                                                                    (delay
                                                                    [(lam lookup_tail_128
                                                                    [lookup_self
                                                                    lookup_tail_128])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_123]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_126
                                                                    vpp_policy_b_77]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_125]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_123]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_123]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_88]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_80]])
                                                                    (delay
                                                                    [(lam vpp_tail_92
                                                                    [vpp_self_72
                                                                    vpp_tail_92
                                                                    vpp_acc_74])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_73]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_87
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_86]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_84]])
                                                                    (delay
                                                                    [(lam vpp_tail_92
                                                                    [vpp_self_72
                                                                    vpp_tail_92
                                                                    vpp_acc_74])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_73]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_85
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_84]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_83]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_82]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_146]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_81]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_80]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_150]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_79]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_73]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_73]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_69]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_157]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_156]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_155]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_161]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    [(lam y_61_int_63
                                                                    [(builtin subtractInteger)
                                                                    WS_TOTAL_COLL
                                                                    y_61_int_63])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]])]))]))]))
                                                                    [(lam x_35_int_38
                                                                    [(lam y_36_int_39
                                                                    [(builtin multiplyInteger)
                                                                    x_35_int_38
                                                                    y_36_int_39])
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
                                                                    PERP_DATUM]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]]])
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
                                                                    PERP_DATUM]]]])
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
                                                                    PERP_CONTEXT]]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_719
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_719
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_557
                                                                    [(lam WS_MARGIN_LHS
                                                                    [(lam WS_MARGIN_RHS_1
                                                                    [(lam WS_MARGIN_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam lt_result_329
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_329
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_MARGIN_LHS
                                                                    WS_MARGIN_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam or_left_342
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    or_left_342
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam x_336_int_340
                                                                    [(builtin lessThanInteger)
                                                                    WS_TOTAL_COLL
                                                                    x_336_int_340])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]])]))
                                                                    [(lam x_330_int_334
                                                                    [(builtin lessThanInteger)
                                                                    x_330_int_334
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAYOUT_HOUSE
                                                                    [(lam WS_LIQUIDATOR_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_449_int_452
                                                                    [(builtin lessThanInteger)
                                                                    WS_LIQUIDATOR_PAID
                                                                    y_449_int_452])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_HOUSE_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_HOUSE_PAID
                                                                    WS_PAYOUT_HOUSE]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_466
                                                                    [(lam vpp_name_b_467
                                                                    [(lam pair_550
                                                                    [(lam txfields_544
                                                                    [(lam tl_545
                                                                    [(lam tl_546
                                                                    [(lam vpp_outs_d_458
                                                                    [(lam vpp_outs_l_459
                                                                    [(lam vpp_walker_460
                                                                    [vpp_walker_460
                                                                    vpp_outs_l_459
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
                                                                    (lam vpp_self_461
                                                                    (lam vpp_lst_462
                                                                    (lam vpp_acc_463
                                                                    [(lam vpp_empty_482
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_482
                                                                    (delay
                                                                    vpp_acc_463)
                                                                    (delay
                                                                    [(lam vpp_head_468
                                                                    [(lam pair_539
                                                                    [(lam vpp_oflds_469
                                                                    [(lam vpp_addr_470
                                                                    [(lam pair_535
                                                                    [(lam vpp_aflds_471
                                                                    [(lam vpp_cred_472
                                                                    [(lam vpp_cpair_473
                                                                    [(lam vpp_ctag_474
                                                                    [(lam vpp_ispk_483
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_483
                                                                    (delay
                                                                    [(lam vpp_cflds_475
                                                                    [(lam vpp_apkh_476
                                                                    [(lam vpp_match_484
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_484
                                                                    (delay
                                                                    [(lam tl_525
                                                                    [(lam vpp_val_477
                                                                    [(lam vpp_outer_478
                                                                    [(lam vpp_amt_479
                                                                    [(lam vpp_acc1_480
                                                                    [(lam vpp_tail_481
                                                                    [vpp_self_461
                                                                    vpp_tail_481
                                                                    vpp_acc1_480])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_462]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_463
                                                                    vpp_amt_479]])
                                                                    [(lam lookup_fn_511
                                                                    [lookup_fn_511
                                                                    vpp_outer_478])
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
                                                                    (lam lookup_lst_512
                                                                    [(lam lookup_empty_513
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_513
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_514
                                                                    [(lam lookup_key_515
                                                                    [(lam lookup_match_516
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_516
                                                                    (delay
                                                                    [(lam voa_inner_m_492
                                                                    [(lam voa_inner_p_493
                                                                    [(lam lookup_fn_497
                                                                    [lookup_fn_497
                                                                    voa_inner_p_493])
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
                                                                    (lam lookup_lst_498
                                                                    [(lam lookup_empty_499
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_499
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_500
                                                                    [(lam lookup_key_501
                                                                    [(lam lookup_match_502
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_502
                                                                    (delay
                                                                    [(lam voa_amount_d_494
                                                                    [(builtin unIData)
                                                                    voa_amount_d_494])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_500]])
                                                                    (delay
                                                                    [(lam lookup_tail_503
                                                                    [lookup_self
                                                                    lookup_tail_503])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_498]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_501
                                                                    vpp_name_b_467]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_500]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_498]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_498]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_492]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_514]])
                                                                    (delay
                                                                    [(lam lookup_tail_517
                                                                    [lookup_self
                                                                    lookup_tail_517])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_512]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_515
                                                                    vpp_policy_b_466]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_514]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_512]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_512]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_525]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_469]])
                                                                    (delay
                                                                    [(lam vpp_tail_481
                                                                    [vpp_self_461
                                                                    vpp_tail_481
                                                                    vpp_acc_463])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_462]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_476
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_475]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_473]])
                                                                    (delay
                                                                    [(lam vpp_tail_481
                                                                    [vpp_self_461
                                                                    vpp_tail_481
                                                                    vpp_acc_463])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_462]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_474
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_473]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_472]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_471]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_535]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_470]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_469]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_539]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_468]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_462]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_462]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_458]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_546]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_545]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_544]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_550]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam vpp_policy_b_361
                                                                    [(lam vpp_name_b_362
                                                                    [(lam pair_445
                                                                    [(lam txfields_439
                                                                    [(lam tl_440
                                                                    [(lam tl_441
                                                                    [(lam vpp_outs_d_353
                                                                    [(lam vpp_outs_l_354
                                                                    [(lam vpp_walker_355
                                                                    [vpp_walker_355
                                                                    vpp_outs_l_354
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
                                                                    (lam vpp_self_356
                                                                    (lam vpp_lst_357
                                                                    (lam vpp_acc_358
                                                                    [(lam vpp_empty_377
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_377
                                                                    (delay
                                                                    vpp_acc_358)
                                                                    (delay
                                                                    [(lam vpp_head_363
                                                                    [(lam pair_434
                                                                    [(lam vpp_oflds_364
                                                                    [(lam vpp_addr_365
                                                                    [(lam pair_430
                                                                    [(lam vpp_aflds_366
                                                                    [(lam vpp_cred_367
                                                                    [(lam vpp_cpair_368
                                                                    [(lam vpp_ctag_369
                                                                    [(lam vpp_ispk_378
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_378
                                                                    (delay
                                                                    [(lam vpp_cflds_370
                                                                    [(lam vpp_apkh_371
                                                                    [(lam vpp_match_379
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_379
                                                                    (delay
                                                                    [(lam tl_420
                                                                    [(lam vpp_val_372
                                                                    [(lam vpp_outer_373
                                                                    [(lam vpp_amt_374
                                                                    [(lam vpp_acc1_375
                                                                    [(lam vpp_tail_376
                                                                    [vpp_self_356
                                                                    vpp_tail_376
                                                                    vpp_acc1_375])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_357]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_358
                                                                    vpp_amt_374]])
                                                                    [(lam lookup_fn_406
                                                                    [lookup_fn_406
                                                                    vpp_outer_373])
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
                                                                    (lam lookup_lst_407
                                                                    [(lam lookup_empty_408
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_408
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_409
                                                                    [(lam lookup_key_410
                                                                    [(lam lookup_match_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_411
                                                                    (delay
                                                                    [(lam voa_inner_m_387
                                                                    [(lam voa_inner_p_388
                                                                    [(lam lookup_fn_392
                                                                    [lookup_fn_392
                                                                    voa_inner_p_388])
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
                                                                    (lam lookup_lst_393
                                                                    [(lam lookup_empty_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_394
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_395
                                                                    [(lam lookup_key_396
                                                                    [(lam lookup_match_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_397
                                                                    (delay
                                                                    [(lam voa_amount_d_389
                                                                    [(builtin unIData)
                                                                    voa_amount_d_389])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_395]])
                                                                    (delay
                                                                    [(lam lookup_tail_398
                                                                    [lookup_self
                                                                    lookup_tail_398])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_393]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_396
                                                                    vpp_name_b_362]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_393]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_393]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_387]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_409]])
                                                                    (delay
                                                                    [(lam lookup_tail_412
                                                                    [lookup_self
                                                                    lookup_tail_412])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_407]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_410
                                                                    vpp_policy_b_361]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_407]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_407]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_372]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_364]])
                                                                    (delay
                                                                    [(lam vpp_tail_376
                                                                    [vpp_self_356
                                                                    vpp_tail_376
                                                                    vpp_acc_358])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_357]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_371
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
                                                                    PERP_REDEEMER]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_370]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_368]])
                                                                    (delay
                                                                    [(lam vpp_tail_376
                                                                    [vpp_self_356
                                                                    vpp_tail_376
                                                                    vpp_acc_358])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_357]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_369
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_368]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_367]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_366]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_365]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_364]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_363]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_357]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_357]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_441]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_440]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_439]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_445]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    [(lam y_345_int_347
                                                                    [(builtin subtractInteger)
                                                                    WS_TOTAL_COLL
                                                                    y_345_int_347])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]]])]))]))
                                                                    [(lam y_321_int_323
                                                                    [(builtin multiplyInteger)
                                                                    WS_MARGIN_RHS_1
                                                                    y_321_int_323])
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
                                                                    PERP_DATUM]]]]]]]]]])
                                                                    [(lam x_312_int_315
                                                                    [(lam y_313_int_316
                                                                    [(builtin multiplyInteger)
                                                                    x_312_int_315
                                                                    y_313_int_316])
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
                                                                    PERP_DATUM]]]]]]]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]]]])
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 10000)
                                                                    WS_EQUITY_SCALED]])
                                                                    [(lam pair_304
                                                                    [(lam txfields_286
                                                                    [(lam tl_287
                                                                    [(lam tl_288
                                                                    [(lam tl_289
                                                                    [(lam tl_290
                                                                    [(lam tl_291
                                                                    [(lam tl_292
                                                                    [(lam tl_293
                                                                    [(lam tl_294
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_276
                                                                    [check_sig_276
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
                                                                    PERP_REDEEMER]]]]]])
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
                                                                    (lam sigs_274
                                                                    (lam pkh_275
                                                                    [(lam empty_278
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_278
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_280
                                                                    [(lam match_282
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_282
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_284
                                                                    [self
                                                                    rest_284
                                                                    pkh_275])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_274]])]))
                                                                    [(builtin equalsData)
                                                                    sig_280
                                                                    pkh_275]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_274]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_274]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_294]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_293]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_292]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_291]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_290]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_289]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_288]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_286]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_304]])
                                                                    [(builtin unConstrData)
                                                                    PERP_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(lam x_709_int_712
                                                                    [(lam y_710_int_713
                                                                    [(builtin addInteger)
                                                                    x_709_int_712
                                                                    y_710_int_713])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    PERP_DATUM]]]]]]]]]]])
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
                                                                    PERP_DATUM]]]]]]]]]]])
                                                                    [(builtin addInteger)
                                                                    WS_COLL_SCALED
                                                                    WS_PNL_SCALED]])
                                                                    [(lam x_697_int_700
                                                                    [(lam y_698_int_701
                                                                    [(builtin multiplyInteger)
                                                                    x_697_int_700
                                                                    y_698_int_701])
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
                                                                    PERP_DATUM]]]]]]]]])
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
                                                                    PERP_DATUM]]]]]]]]]]])
                                                                    [(lam x_691_int_694
                                                                    [(builtin multiplyInteger)
                                                                    x_691_int_694
                                                                    WS_DELTA])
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
                                                                    PERP_DATUM]]]]]]]]])
                                                                    [(lam x_669_int_672
                                                                    [(builtin subtractInteger)
                                                                    x_669_int_672
                                                                    WS_PRICE])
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
                                                                    PERP_DATUM]]]]]]]]]])
                                                                    (delay
                                                                    (error))]))]))]))]))]))]))
                                                 [(lam pair_633
                                                    [(lam txfields_629
                                                       [(lam tl_630
                                                          [(lam rrid_ins_d_558
                                                             [(lam rrid_ins_l_559
                                                                [(lam rrid_walker_560
                                                                   [rrid_walker_560
                                                                    rrid_ins_l_559])
                                                                  [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam rrid_self_561
                                                                    (lam rrid_lst_562
                                                                    [(lam rrid_empty_585
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_empty_585
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rrid_head_564
                                                                    [(lam pair_624
                                                                    [(lam rrid_iflds_565
                                                                    [(lam tl_621
                                                                    [(lam rrid_txout_566
                                                                    [(lam pair_618
                                                                    [(lam rrid_toflds_567
                                                                    [(lam rrid_addr_568
                                                                    [(lam pair_614
                                                                    [(lam rrid_aflds_569
                                                                    [(lam rrid_cred_570
                                                                    [(lam rrid_cpair_571
                                                                    [(lam rrid_ctag_572
                                                                    [(lam rrid_isscr_586
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_isscr_586
                                                                    (delay
                                                                    [(lam rrid_cflds_573
                                                                    [(lam rrid_ahash_574
                                                                    [(lam rrid_hashe_587
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_hashe_587
                                                                    (delay
                                                                    [(lam tl_604
                                                                    [(lam tl_605
                                                                    [(lam rrid_dat_d_575
                                                                    [(lam rrid_dat_p_576
                                                                    [(lam rrid_dat_t_577
                                                                    [(lam rrid_isinl_588
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_isinl_588
                                                                    (delay
                                                                    [(lam rrid_dat_f_578
                                                                    [(lam rrid_inl_d_579
                                                                    [(lam rrid_inl_p_580
                                                                    [(lam rrid_inl_f_581
                                                                    [(lam rrid_tgt_d_582
                                                                    [(builtin unIData)
                                                                    rrid_tgt_d_582])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_inl_f_581]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_inl_p_580]])
                                                                    [(builtin unConstrData)
                                                                    rrid_inl_d_579]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_dat_f_578]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_dat_p_576]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rrid_dat_t_577
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rrid_dat_p_576]])
                                                                    [(builtin unConstrData)
                                                                    rrid_dat_d_575]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_605]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_604]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_toflds_567]])
                                                                    (delay
                                                                    [(lam rrid_tail_584
                                                                    [rrid_self_561
                                                                    rrid_tail_584])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_lst_562]])]))
                                                                    [(builtin equalsData)
                                                                    rrid_ahash_574
                                                                    ORACLE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_cflds_573]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_cpair_571]])
                                                                    (delay
                                                                    [(lam rrid_tail_584
                                                                    [rrid_self_561
                                                                    rrid_tail_584])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_lst_562]])]))
                                                                    [(builtin equalsInteger)
                                                                    rrid_ctag_572
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rrid_cpair_571]])
                                                                    [(builtin unConstrData)
                                                                    rrid_cred_570]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_aflds_569]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_614]])
                                                                    [(builtin unConstrData)
                                                                    rrid_addr_568]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_toflds_567]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_618]])
                                                                    [(builtin unConstrData)
                                                                    rrid_txout_566]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_621]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_iflds_565]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_624]])
                                                                    [(builtin unConstrData)
                                                                    rrid_head_564]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_lst_562]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rrid_lst_562]]))]])
                                                               [(builtin unListData)
                                                                 rrid_ins_d_558]])
                                                            [(force
                                                               (builtin headList))
                                                              tl_630]])
                                                         [(force
                                                            (builtin tailList))
                                                           txfields_629]])
                                                      [(force
                                                         (force
                                                           (builtin sndPair)))
                                                        pair_633]])
                                                   [(builtin unConstrData)
                                                     PERP_CONTEXT]]])
                                              [(builtin bData)
                                                (con bytestring #0123456789abcdef0123456789abcdef0123456789abcdef01234567)]])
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