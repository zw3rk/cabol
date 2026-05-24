(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam TREASURY_CONTEXT
           [(lam v3_ctx_tail1
              [(lam v3_ctx_tail2
                 [(lam v3_scriptInfo
                    [(lam v3_si_pair
                       [(lam v3_si_fields
                          [(lam v3_si_tail
                             [(lam v3_maybeDatum
                                [(lam v3_md_pair
                                   [(lam v3_md_fields
                                      [(lam TREASURY_DATUM
                                         [(lam PROP_SCRIPT
                                            [(lam WS_PROP_STATE
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam eq_result_85
                                                      (force
                                                        [(force
                                                           (builtin ifThenElse))
                                                          eq_result_85
                                                          (delay
                                                            (con bool False))
                                                          (delay
                                                            (con bool True))]))
                                                     [(builtin equalsInteger)
                                                       WS_PROP_STATE
                                                       (con integer 1)]]
                                                   (delay (error))
                                                   (delay
                                                     [(lam WS_PROP_PAYLOAD
                                                        [(lam WS_AMT_CACHE_uw_178
                                                           [(lam WS_AMT_BS
                                                              [(lam WS_CONCAT
                                                                 [(lam WS_EXPECTED
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_194
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_194
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsByteString)
                                                                    WS_PROP_PAYLOAD
                                                                    WS_EXPECTED]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAID_AMT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_295_int_298
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID_AMT
                                                                    y_295_int_298])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_207
                                                                    [(lam vpp_name_b_208
                                                                    [(lam pair_291
                                                                    [(lam txfields_285
                                                                    [(lam tl_286
                                                                    [(lam tl_287
                                                                    [(lam vpp_outs_d_199
                                                                    [(lam vpp_outs_l_200
                                                                    [(lam vpp_walker_201
                                                                    [vpp_walker_201
                                                                    vpp_outs_l_200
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
                                                                    (lam vpp_self_202
                                                                    (lam vpp_lst_203
                                                                    (lam vpp_acc_204
                                                                    [(lam vpp_empty_223
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_223
                                                                    (delay
                                                                    vpp_acc_204)
                                                                    (delay
                                                                    [(lam vpp_head_209
                                                                    [(lam pair_280
                                                                    [(lam vpp_oflds_210
                                                                    [(lam vpp_addr_211
                                                                    [(lam pair_276
                                                                    [(lam vpp_aflds_212
                                                                    [(lam vpp_cred_213
                                                                    [(lam vpp_cpair_214
                                                                    [(lam vpp_ctag_215
                                                                    [(lam vpp_ispk_224
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_224
                                                                    (delay
                                                                    [(lam vpp_cflds_216
                                                                    [(lam vpp_apkh_217
                                                                    [(lam vpp_match_225
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_225
                                                                    (delay
                                                                    [(lam tl_266
                                                                    [(lam vpp_val_218
                                                                    [(lam vpp_outer_219
                                                                    [(lam vpp_amt_220
                                                                    [(lam vpp_acc1_221
                                                                    [(lam vpp_tail_222
                                                                    [vpp_self_202
                                                                    vpp_tail_222
                                                                    vpp_acc1_221])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_203]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_204
                                                                    vpp_amt_220]])
                                                                    [(lam lookup_fn_252
                                                                    [lookup_fn_252
                                                                    vpp_outer_219])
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
                                                                    (lam lookup_lst_253
                                                                    [(lam lookup_empty_254
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_254
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_255
                                                                    [(lam lookup_key_256
                                                                    [(lam lookup_match_257
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_257
                                                                    (delay
                                                                    [(lam voa_inner_m_233
                                                                    [(lam voa_inner_p_234
                                                                    [(lam lookup_fn_238
                                                                    [lookup_fn_238
                                                                    voa_inner_p_234])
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
                                                                    (lam lookup_lst_239
                                                                    [(lam lookup_empty_240
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_240
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_241
                                                                    [(lam lookup_key_242
                                                                    [(lam lookup_match_243
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_243
                                                                    (delay
                                                                    [(lam voa_amount_d_235
                                                                    [(builtin unIData)
                                                                    voa_amount_d_235])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_241]])
                                                                    (delay
                                                                    [(lam lookup_tail_244
                                                                    [lookup_self
                                                                    lookup_tail_244])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_239]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_242
                                                                    vpp_name_b_208]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_241]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_239]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_239]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_233]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_255]])
                                                                    (delay
                                                                    [(lam lookup_tail_258
                                                                    [lookup_self
                                                                    lookup_tail_258])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_253]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_256
                                                                    vpp_policy_b_207]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_253]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_253]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_218]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_266]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_210]])
                                                                    (delay
                                                                    [(lam vpp_tail_222
                                                                    [vpp_self_202
                                                                    vpp_tail_222
                                                                    vpp_acc_204])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_203]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_217
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_216]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_214]])
                                                                    (delay
                                                                    [(lam vpp_tail_222
                                                                    [vpp_self_202
                                                                    vpp_tail_222
                                                                    vpp_acc_204])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_203]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_215
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_214]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_213]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_212]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_276]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_211]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_210]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_280]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_209]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_203]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_203]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_199]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_287]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_285]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_291]])
                                                                    [(builtin unConstrData)
                                                                    TREASURY_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #5452)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #54525452545254525452545254525452545254525452545254525452)]]])]))
                                                                   [(builtin sha2_256)
                                                                    WS_CONCAT]])
                                                                [(lam fnarg_uw_184
                                                                   [(builtin appendByteString)
                                                                    fnarg_uw_184
                                                                    WS_AMT_BS])
                                                                  [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]])
                                                             [(builtin integerToByteString)
                                                               (con bool True)
                                                               (con integer 8)
                                                               WS_AMT_CACHE_uw_178]])
                                                          [(builtin unIData)
                                                            [(force
                                                               (builtin headList))
                                                              [(force
                                                                 (builtin tailList))
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  [(builtin unConstrData)
                                                                    TREASURY_DATUM]]]]]])
                                                       [(lam pair_175
                                                          [(lam txfields_173
                                                             [(lam rid_ins_d_86
                                                                [(lam rid_ins_l_87
                                                                   [(lam rid_walker_88
                                                                    [rid_walker_88
                                                                    rid_ins_l_87])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam rid_self_89
                                                                    (lam rid_lst_90
                                                                    [(lam rid_empty_113
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_empty_113
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rid_head_92
                                                                    [(lam pair_168
                                                                    [(lam rid_iflds_93
                                                                    [(lam tl_165
                                                                    [(lam rid_txout_94
                                                                    [(lam pair_162
                                                                    [(lam rid_toflds_95
                                                                    [(lam rid_addr_96
                                                                    [(lam pair_158
                                                                    [(lam rid_aflds_97
                                                                    [(lam rid_cred_98
                                                                    [(lam rid_cpair_99
                                                                    [(lam rid_ctag_100
                                                                    [(lam rid_isscr_114
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isscr_114
                                                                    (delay
                                                                    [(lam rid_cflds_101
                                                                    [(lam rid_ahash_102
                                                                    [(lam rid_hashe_115
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_hashe_115
                                                                    (delay
                                                                    [(lam tl_148
                                                                    [(lam tl_149
                                                                    [(lam rid_dat_d_103
                                                                    [(lam rid_dat_p_104
                                                                    [(lam rid_dat_t_105
                                                                    [(lam rid_isinl_116
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isinl_116
                                                                    (delay
                                                                    [(lam rid_dat_f_106
                                                                    [(lam rid_inl_d_107
                                                                    [(lam rid_inl_p_108
                                                                    [(lam rid_inl_f_109
                                                                    [(lam tl_125
                                                                    [(lam tl_126
                                                                    [(lam tl_127
                                                                    [(lam tl_128
                                                                    [(lam tl_129
                                                                    [(lam tl_130
                                                                    [(lam tl_131
                                                                    [(lam tl_132
                                                                    [(lam rid_tgt_d_110
                                                                    [(builtin unBData)
                                                                    rid_tgt_d_110])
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
                                                                    tl_125]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_inl_f_109]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_inl_p_108]])
                                                                    [(builtin unConstrData)
                                                                    rid_inl_d_107]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_dat_f_106]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_dat_p_104]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rid_dat_t_105
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_dat_p_104]])
                                                                    [(builtin unConstrData)
                                                                    rid_dat_d_103]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_149]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_148]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_toflds_95]])
                                                                    (delay
                                                                    [(lam rid_tail_112
                                                                    [rid_self_89
                                                                    rid_tail_112])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_90]])]))
                                                                    [(builtin equalsData)
                                                                    rid_ahash_102
                                                                    PROP_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_cflds_101]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_cpair_99]])
                                                                    (delay
                                                                    [(lam rid_tail_112
                                                                    [rid_self_89
                                                                    rid_tail_112])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_90]])]))
                                                                    [(builtin equalsInteger)
                                                                    rid_ctag_100
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_cpair_99]])
                                                                    [(builtin unConstrData)
                                                                    rid_cred_98]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_aflds_97]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_158]])
                                                                    [(builtin unConstrData)
                                                                    rid_addr_96]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_toflds_95]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_162]])
                                                                    [(builtin unConstrData)
                                                                    rid_txout_94]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_165]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_iflds_93]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_168]])
                                                                    [(builtin unConstrData)
                                                                    rid_head_92]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_lst_90]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rid_lst_90]]))]])
                                                                  [(builtin unListData)
                                                                    rid_ins_d_86]])
                                                               [(force
                                                                  (builtin headList))
                                                                 txfields_173]])
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              pair_175]])
                                                         [(builtin unConstrData)
                                                           TREASURY_CONTEXT]]])]))
                                              [(lam pair_78
                                                 [(lam txfields_76
                                                    [(lam rid_ins_d_1
                                                       [(lam rid_ins_l_2
                                                          [(lam rid_walker_3
                                                             [rid_walker_3
                                                               rid_ins_l_2])
                                                            [(lam f
                                                               [(lam x
                                                                  [f
                                                                    (lam v
                                                                    [x x v])])
                                                                 (lam x
                                                                   [f
                                                                    (lam v
                                                                    [x x v])])])
                                                              (lam rid_self_4
                                                                (lam rid_lst_5
                                                                  [(lam rid_empty_28
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_empty_28
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rid_head_7
                                                                    [(lam pair_71
                                                                    [(lam rid_iflds_8
                                                                    [(lam tl_68
                                                                    [(lam rid_txout_9
                                                                    [(lam pair_65
                                                                    [(lam rid_toflds_10
                                                                    [(lam rid_addr_11
                                                                    [(lam pair_61
                                                                    [(lam rid_aflds_12
                                                                    [(lam rid_cred_13
                                                                    [(lam rid_cpair_14
                                                                    [(lam rid_ctag_15
                                                                    [(lam rid_isscr_29
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isscr_29
                                                                    (delay
                                                                    [(lam rid_cflds_16
                                                                    [(lam rid_ahash_17
                                                                    [(lam rid_hashe_30
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_hashe_30
                                                                    (delay
                                                                    [(lam tl_51
                                                                    [(lam tl_52
                                                                    [(lam rid_dat_d_18
                                                                    [(lam rid_dat_p_19
                                                                    [(lam rid_dat_t_20
                                                                    [(lam rid_isinl_31
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rid_isinl_31
                                                                    (delay
                                                                    [(lam rid_dat_f_21
                                                                    [(lam rid_inl_d_22
                                                                    [(lam rid_inl_p_23
                                                                    [(lam rid_inl_f_24
                                                                    [(lam tl_40
                                                                    [(lam tl_41
                                                                    [(lam rid_tgt_d_25
                                                                    [(builtin unIData)
                                                                    rid_tgt_d_25])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_41]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_40]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_inl_f_24]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_inl_p_23]])
                                                                    [(builtin unConstrData)
                                                                    rid_inl_d_22]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_dat_f_21]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_dat_p_19]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rid_dat_t_20
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_dat_p_19]])
                                                                    [(builtin unConstrData)
                                                                    rid_dat_d_18]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_52]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_51]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_toflds_10]])
                                                                    (delay
                                                                    [(lam rid_tail_27
                                                                    [rid_self_4
                                                                    rid_tail_27])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_5]])]))
                                                                    [(builtin equalsData)
                                                                    rid_ahash_17
                                                                    PROP_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_cflds_16]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rid_cpair_14]])
                                                                    (delay
                                                                    [(lam rid_tail_27
                                                                    [rid_self_4
                                                                    rid_tail_27])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_lst_5]])]))
                                                                    [(builtin equalsInteger)
                                                                    rid_ctag_15
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rid_cpair_14]])
                                                                    [(builtin unConstrData)
                                                                    rid_cred_13]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_aflds_12]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_61]])
                                                                    [(builtin unConstrData)
                                                                    rid_addr_11]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_toflds_10]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_65]])
                                                                    [(builtin unConstrData)
                                                                    rid_txout_9]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_68]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rid_iflds_8]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_71]])
                                                                    [(builtin unConstrData)
                                                                    rid_head_7]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rid_lst_5]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rid_lst_5]]))]])
                                                         [(builtin unListData)
                                                           rid_ins_d_1]])
                                                      [(force
                                                         (builtin headList))
                                                        txfields_76]])
                                                   [(force
                                                      (force (builtin sndPair)))
                                                     pair_78]])
                                                [(builtin unConstrData)
                                                  TREASURY_CONTEXT]]])
                                           [(builtin bData)
                                             (con bytestring #babababababababababababababababababababababababababababa)]])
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