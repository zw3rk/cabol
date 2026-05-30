(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam LISTING_CONTEXT
           [(lam v3_ctx_tail1
              [(lam LISTING_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam LISTING_DATUM
                                            [(lam MARKET_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_784
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_784
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             LISTING_REDEEMER]]]]]
                                                   (delay
                                                     [(lam WS_ROYALTY_AMT
                                                        [(lam WS_MARKET_AMT
                                                           [(lam WS_SELLER_AMT
                                                              [(lam WS_SELLER_PAID
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_SELLER_PAID
                                                                    WS_SELLER_AMT]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ROYALTY_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_ROYALTY_PAID
                                                                    WS_ROYALTY_AMT]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MARKET_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_MARKET_PAID
                                                                    WS_MARKET_AMT]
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
                                                                    LISTING_DATUM]]]]]]]]]]])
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
                                                                    LISTING_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam vpp_policy_b_150
                                                                    [(lam vpp_name_b_151
                                                                    [(lam pair_234
                                                                    [(lam txfields_228
                                                                    [(lam tl_229
                                                                    [(lam tl_230
                                                                    [(lam vpp_outs_d_142
                                                                    [(lam vpp_outs_l_143
                                                                    [(lam vpp_walker_144
                                                                    [vpp_walker_144
                                                                    vpp_outs_l_143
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
                                                                    (lam vpp_self_145
                                                                    (lam vpp_lst_146
                                                                    (lam vpp_acc_147
                                                                    [(lam vpp_empty_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_166
                                                                    (delay
                                                                    vpp_acc_147)
                                                                    (delay
                                                                    [(lam vpp_head_152
                                                                    [(lam pair_223
                                                                    [(lam vpp_oflds_153
                                                                    [(lam vpp_addr_154
                                                                    [(lam pair_219
                                                                    [(lam vpp_aflds_155
                                                                    [(lam vpp_cred_156
                                                                    [(lam vpp_cpair_157
                                                                    [(lam vpp_ctag_158
                                                                    [(lam vpp_ispk_167
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_167
                                                                    (delay
                                                                    [(lam vpp_cflds_159
                                                                    [(lam vpp_apkh_160
                                                                    [(lam vpp_match_168
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_168
                                                                    (delay
                                                                    [(lam tl_209
                                                                    [(lam vpp_val_161
                                                                    [(lam vpp_outer_162
                                                                    [(lam vpp_amt_163
                                                                    [(lam vpp_acc1_164
                                                                    [(lam vpp_tail_165
                                                                    [vpp_self_145
                                                                    vpp_tail_165
                                                                    vpp_acc1_164])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_146]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_147
                                                                    vpp_amt_163]])
                                                                    [(lam lookup_fn_195
                                                                    [lookup_fn_195
                                                                    vpp_outer_162])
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
                                                                    (lam lookup_lst_196
                                                                    [(lam lookup_empty_197
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_197
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_198
                                                                    [(lam lookup_key_199
                                                                    [(lam lookup_match_200
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_200
                                                                    (delay
                                                                    [(lam voa_inner_m_176
                                                                    [(lam voa_inner_p_177
                                                                    [(lam lookup_fn_181
                                                                    [lookup_fn_181
                                                                    voa_inner_p_177])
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
                                                                    (lam lookup_lst_182
                                                                    [(lam lookup_empty_183
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_183
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_184
                                                                    [(lam lookup_key_185
                                                                    [(lam lookup_match_186
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_186
                                                                    (delay
                                                                    [(lam voa_amount_d_178
                                                                    [(builtin unIData)
                                                                    voa_amount_d_178])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_184]])
                                                                    (delay
                                                                    [(lam lookup_tail_187
                                                                    [lookup_self
                                                                    lookup_tail_187])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_182]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_185
                                                                    vpp_name_b_151]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_184]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_182]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_182]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_176]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_198]])
                                                                    (delay
                                                                    [(lam lookup_tail_201
                                                                    [lookup_self
                                                                    lookup_tail_201])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_196]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_199
                                                                    vpp_policy_b_150]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_198]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_196]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_196]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_161]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_209]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_153]])
                                                                    (delay
                                                                    [(lam vpp_tail_165
                                                                    [vpp_self_145
                                                                    vpp_tail_165
                                                                    vpp_acc_147])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_146]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_160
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
                                                                    LISTING_DATUM]]]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_159]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_157]])
                                                                    (delay
                                                                    [(lam vpp_tail_165
                                                                    [vpp_self_145
                                                                    vpp_tail_165
                                                                    vpp_acc_147])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_146]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_158
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_157]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_156]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_155]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_219]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_154]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_153]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_223]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_152]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_146]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_146]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_142]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_230]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_229]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_228]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_234]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                [(lam vpp_policy_b_47
                                                                   [(lam vpp_name_b_48
                                                                    [(lam pair_131
                                                                    [(lam txfields_125
                                                                    [(lam tl_126
                                                                    [(lam tl_127
                                                                    [(lam vpp_outs_d_39
                                                                    [(lam vpp_outs_l_40
                                                                    [(lam vpp_walker_41
                                                                    [vpp_walker_41
                                                                    vpp_outs_l_40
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
                                                                    (lam vpp_self_42
                                                                    (lam vpp_lst_43
                                                                    (lam vpp_acc_44
                                                                    [(lam vpp_empty_63
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_63
                                                                    (delay
                                                                    vpp_acc_44)
                                                                    (delay
                                                                    [(lam vpp_head_49
                                                                    [(lam pair_120
                                                                    [(lam vpp_oflds_50
                                                                    [(lam vpp_addr_51
                                                                    [(lam pair_116
                                                                    [(lam vpp_aflds_52
                                                                    [(lam vpp_cred_53
                                                                    [(lam vpp_cpair_54
                                                                    [(lam vpp_ctag_55
                                                                    [(lam vpp_ispk_64
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_64
                                                                    (delay
                                                                    [(lam vpp_cflds_56
                                                                    [(lam vpp_apkh_57
                                                                    [(lam vpp_match_65
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_65
                                                                    (delay
                                                                    [(lam tl_106
                                                                    [(lam vpp_val_58
                                                                    [(lam vpp_outer_59
                                                                    [(lam vpp_amt_60
                                                                    [(lam vpp_acc1_61
                                                                    [(lam vpp_tail_62
                                                                    [vpp_self_42
                                                                    vpp_tail_62
                                                                    vpp_acc1_61])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_43]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_44
                                                                    vpp_amt_60]])
                                                                    [(lam lookup_fn_92
                                                                    [lookup_fn_92
                                                                    vpp_outer_59])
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
                                                                    (lam lookup_lst_93
                                                                    [(lam lookup_empty_94
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_94
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_95
                                                                    [(lam lookup_key_96
                                                                    [(lam lookup_match_97
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_97
                                                                    (delay
                                                                    [(lam voa_inner_m_73
                                                                    [(lam voa_inner_p_74
                                                                    [(lam lookup_fn_78
                                                                    [lookup_fn_78
                                                                    voa_inner_p_74])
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
                                                                    (lam lookup_lst_79
                                                                    [(lam lookup_empty_80
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_80
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_81
                                                                    [(lam lookup_key_82
                                                                    [(lam lookup_match_83
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_83
                                                                    (delay
                                                                    [(lam voa_amount_d_75
                                                                    [(builtin unIData)
                                                                    voa_amount_d_75])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_81]])
                                                                    (delay
                                                                    [(lam lookup_tail_84
                                                                    [lookup_self
                                                                    lookup_tail_84])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_79]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_82
                                                                    vpp_name_b_48]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_81]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_79]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_79]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_73]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_95]])
                                                                    (delay
                                                                    [(lam lookup_tail_98
                                                                    [lookup_self
                                                                    lookup_tail_98])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_93]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_96
                                                                    vpp_policy_b_47]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_95]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_93]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_93]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_58]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_106]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_50]])
                                                                    (delay
                                                                    [(lam vpp_tail_62
                                                                    [vpp_self_42
                                                                    vpp_tail_62
                                                                    vpp_acc_44])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_43]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_57
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_56]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_54]])
                                                                    (delay
                                                                    [(lam vpp_tail_62
                                                                    [vpp_self_42
                                                                    vpp_tail_62
                                                                    vpp_acc_44])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_43]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_55
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_54]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_53]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_52]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_116]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_51]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_50]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_120]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_49]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_43]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_43]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_39]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_127]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_126]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_125]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_131]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                  [(builtin bData)
                                                                    (con bytestring #)]]])
                                                             [(lam x_26
                                                                [(builtin subtractInteger)
                                                                  x_26
                                                                  WS_MARKET_AMT])
                                                               [(lam x_30_int_33
                                                                  [(builtin subtractInteger)
                                                                    x_30_int_33
                                                                    WS_ROYALTY_AMT])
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
                                                                    LISTING_DATUM]]]]]]]]]])
                                                          [(lam x_14
                                                             [(builtin divideInteger)
                                                               x_14
                                                               (con integer 10000)])
                                                            [(lam x_18_int_21
                                                               [(lam y_19_int_22
                                                                  [(builtin multiplyInteger)
                                                                    x_18_int_21
                                                                    y_19_int_22])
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
                                                                    LISTING_DATUM]]]]]]]]]]]])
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
                                                                    LISTING_DATUM]]]]]]]]]])
                                                       [(lam x_2
                                                          [(builtin divideInteger)
                                                            x_2
                                                            (con integer 10000)])
                                                         [(lam x_6_int_9
                                                            [(lam y_7_int_10
                                                               [(builtin multiplyInteger)
                                                                 x_6_int_9
                                                                 y_7_int_10])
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
                                                                    LISTING_DATUM]]]]]]]]]])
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
                                                                    LISTING_DATUM]]]]]]]]]])
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_779
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_779
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   LISTING_REDEEMER]]]]]
                                                         (delay
                                                           [(lam ignore_476
                                                              [(lam WS_SELLER_ASSET
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_SELLER_ASSET
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                [(lam pair_469
                                                                   [(lam txfields_463
                                                                    [(lam tl_464
                                                                    [(lam tl_465
                                                                    [(lam vpp_outs_d_377
                                                                    [(lam vpp_outs_l_378
                                                                    [(lam vpp_walker_379
                                                                    [vpp_walker_379
                                                                    vpp_outs_l_378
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
                                                                    (lam vpp_self_380
                                                                    (lam vpp_lst_381
                                                                    (lam vpp_acc_382
                                                                    [(lam vpp_empty_401
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_401
                                                                    (delay
                                                                    vpp_acc_382)
                                                                    (delay
                                                                    [(lam vpp_head_387
                                                                    [(lam pair_458
                                                                    [(lam vpp_oflds_388
                                                                    [(lam vpp_addr_389
                                                                    [(lam pair_454
                                                                    [(lam vpp_aflds_390
                                                                    [(lam vpp_cred_391
                                                                    [(lam vpp_cpair_392
                                                                    [(lam vpp_ctag_393
                                                                    [(lam vpp_ispk_402
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_402
                                                                    (delay
                                                                    [(lam vpp_cflds_394
                                                                    [(lam vpp_apkh_395
                                                                    [(lam vpp_match_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_403
                                                                    (delay
                                                                    [(lam tl_444
                                                                    [(lam vpp_val_396
                                                                    [(lam vpp_outer_397
                                                                    [(lam vpp_amt_398
                                                                    [(lam vpp_acc1_399
                                                                    [(lam vpp_tail_400
                                                                    [vpp_self_380
                                                                    vpp_tail_400
                                                                    vpp_acc1_399])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_381]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_382
                                                                    vpp_amt_398]])
                                                                    [(lam lookup_fn_430
                                                                    [lookup_fn_430
                                                                    vpp_outer_397])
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
                                                                    (lam lookup_lst_431
                                                                    [(lam lookup_empty_432
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_432
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_433
                                                                    [(lam lookup_key_434
                                                                    [(lam lookup_match_435
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_435
                                                                    (delay
                                                                    [(lam voa_inner_m_411
                                                                    [(lam voa_inner_p_412
                                                                    [(lam lookup_fn_416
                                                                    [lookup_fn_416
                                                                    voa_inner_p_412])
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
                                                                    (lam lookup_lst_417
                                                                    [(lam lookup_empty_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_418
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_419
                                                                    [(lam lookup_key_420
                                                                    [(lam lookup_match_421
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_421
                                                                    (delay
                                                                    [(lam voa_amount_d_413
                                                                    [(builtin unIData)
                                                                    voa_amount_d_413])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_419]])
                                                                    (delay
                                                                    [(lam lookup_tail_422
                                                                    [lookup_self
                                                                    lookup_tail_422])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_417]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_420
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
                                                                    LISTING_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_419]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_417]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_417]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_433]])
                                                                    (delay
                                                                    [(lam lookup_tail_436
                                                                    [lookup_self
                                                                    lookup_tail_436])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_431]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_434
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_433]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_431]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_431]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_396]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_444]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_388]])
                                                                    (delay
                                                                    [(lam vpp_tail_400
                                                                    [vpp_self_380
                                                                    vpp_tail_400
                                                                    vpp_acc_382])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_381]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_395
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_394]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_392]])
                                                                    (delay
                                                                    [(lam vpp_tail_400
                                                                    [vpp_self_380
                                                                    vpp_tail_400
                                                                    vpp_acc_382])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_381]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_393
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_392]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_391]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_454]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_389]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_388]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_458]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_387]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_381]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_381]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_377]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_464]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_463]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_469]])
                                                                  [(builtin unConstrData)
                                                                    LISTING_CONTEXT]]])
                                                             [(lam pair_374
                                                                [(lam txfields_356
                                                                   [(lam tl_357
                                                                    [(lam tl_358
                                                                    [(lam tl_359
                                                                    [(lam tl_360
                                                                    [(lam tl_361
                                                                    [(lam tl_362
                                                                    [(lam tl_363
                                                                    [(lam tl_364
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_346
                                                                    [check_sig_346
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]])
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
                                                                    (lam sigs_344
                                                                    (lam pkh_345
                                                                    [(lam empty_348
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_348
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_350
                                                                    [(lam match_352
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_352
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_354
                                                                    [self
                                                                    rest_354
                                                                    pkh_345])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_344]])]))
                                                                    [(builtin equalsData)
                                                                    sig_350
                                                                    pkh_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_344]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_344]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_364]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_363]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_362]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_361]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_360]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_359]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_358]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_357]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_356]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_374]])
                                                               [(builtin unConstrData)
                                                                 LISTING_CONTEXT]]])
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_774
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_774
                                                                    (con integer 2)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER]]]]]
                                                               (delay
                                                                 [(lam ignore_770
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_568
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_606
                                                                    [(lam txfields_600
                                                                    [(lam tl_601
                                                                    [(lam tl_602
                                                                    [(lam ash_outs_d_570
                                                                    [(lam ash_outs_l_571
                                                                    [(lam ash_out_572
                                                                    [(lam pair_595
                                                                    [(lam ash_out_fields_573
                                                                    [(lam ash_addr_574
                                                                    [(lam ash_addr_pair_575
                                                                    [(lam ash_addr_fields_576
                                                                    [(lam ash_pc_577
                                                                    [(lam ash_pc_pair_578
                                                                    [(lam ash_pc_tag_579
                                                                    [(lam ash_is_script_582
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_582
                                                                    (delay
                                                                    [(lam ash_pc_fields_580
                                                                    [(lam ash_hash_581
                                                                    [(lam ash_hash_eq_583
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_583
                                                                    (delay
                                                                    [(lam adatum_nil_617
                                                                    [(lam adatum_l_631
                                                                    [(lam adatum_l_632
                                                                    [(lam adatum_l_633
                                                                    [(lam adatum_l_634
                                                                    [(lam adatum_l_635
                                                                    [(lam adatum_l_636
                                                                    [(lam adatum_l_637
                                                                    [(lam adatum_l_638
                                                                    [(lam adatum_exp_620
                                                                    [(lam pair_658
                                                                    [(lam txfields_652
                                                                    [(lam tl_653
                                                                    [(lam tl_654
                                                                    [(lam outputs_d_609
                                                                    [(lam outputs_l_610
                                                                    [(lam txout_611
                                                                    [(lam pair_647
                                                                    [(lam outfields_612
                                                                    [(lam tl_642
                                                                    [(lam tl_643
                                                                    [(lam outdatum_613
                                                                    [(lam dpair_614
                                                                    [(lam dfields_615
                                                                    [(lam adatum_616
                                                                    [(lam eq_621
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_621
                                                                    (delay
                                                                    [(lam WS_ASSET_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_ASSET_AT_OUT
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_763
                                                                    [(lam txfields_757
                                                                    [(lam tl_758
                                                                    [(lam tl_759
                                                                    [(lam sov_outs_d_671
                                                                    [(lam sov_outs_l_672
                                                                    [(lam sov_walker_673
                                                                    [sov_walker_673
                                                                    sov_outs_l_672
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
                                                                    (lam sov_self_674
                                                                    (lam sov_lst_675
                                                                    (lam sov_acc_676
                                                                    [(lam sov_empty_695
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_695
                                                                    (delay
                                                                    sov_acc_676)
                                                                    (delay
                                                                    [(lam sov_head_681
                                                                    [(lam pair_752
                                                                    [(lam sov_toflds_682
                                                                    [(lam sov_addr_683
                                                                    [(lam pair_748
                                                                    [(lam sov_aflds_684
                                                                    [(lam sov_cred_685
                                                                    [(lam sov_cpair_686
                                                                    [(lam sov_ctag_687
                                                                    [(lam sov_isscr_696
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_696
                                                                    (delay
                                                                    [(lam sov_cflds_688
                                                                    [(lam sov_ahash_689
                                                                    [(lam sov_hashe_697
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_697
                                                                    (delay
                                                                    [(lam tl_738
                                                                    [(lam sov_val_690
                                                                    [(lam sov_outer_691
                                                                    [(lam sov_amt_692
                                                                    [(lam sov_acc1_693
                                                                    [(lam sov_tail_694
                                                                    [sov_self_674
                                                                    sov_tail_694
                                                                    sov_acc1_693])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_675]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_676
                                                                    sov_amt_692]])
                                                                    [(lam lookup_fn_724
                                                                    [lookup_fn_724
                                                                    sov_outer_691])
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
                                                                    (lam lookup_lst_725
                                                                    [(lam lookup_empty_726
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_726
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_727
                                                                    [(lam lookup_key_728
                                                                    [(lam lookup_match_729
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_729
                                                                    (delay
                                                                    [(lam voa_inner_m_705
                                                                    [(lam voa_inner_p_706
                                                                    [(lam lookup_fn_710
                                                                    [lookup_fn_710
                                                                    voa_inner_p_706])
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
                                                                    (lam lookup_lst_711
                                                                    [(lam lookup_empty_712
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_712
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_713
                                                                    [(lam lookup_key_714
                                                                    [(lam lookup_match_715
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_715
                                                                    (delay
                                                                    [(lam voa_amount_d_707
                                                                    [(builtin unIData)
                                                                    voa_amount_d_707])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_713]])
                                                                    (delay
                                                                    [(lam lookup_tail_716
                                                                    [lookup_self
                                                                    lookup_tail_716])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_711]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_714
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
                                                                    LISTING_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_713]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_711]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_711]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_705]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_727]])
                                                                    (delay
                                                                    [(lam lookup_tail_730
                                                                    [lookup_self
                                                                    lookup_tail_730])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_725]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_728
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_727]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_725]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_725]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_690]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_738]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_682]])
                                                                    (delay
                                                                    [(lam sov_tail_694
                                                                    [sov_self_674
                                                                    sov_tail_694
                                                                    sov_acc_676])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_675]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_689
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_688]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_686]])
                                                                    (delay
                                                                    [(lam sov_tail_694
                                                                    [sov_self_674
                                                                    sov_tail_694
                                                                    sov_acc_676])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_675]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_687
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_686]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_685]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_748]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_683]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_682]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_752]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_675]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_675]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_671]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_759]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_758]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_757]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_763]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_616
                                                                    adatum_exp_620]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_615]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_614]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_613]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_643]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_642]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_612]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_647]])
                                                                    [(builtin unConstrData)
                                                                    txout_611]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_610]])
                                                                    [(builtin unListData)
                                                                    outputs_d_609]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_654]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_653]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_652]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_658]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_638]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]
                                                                    adatum_l_637]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]]
                                                                    adatum_l_636]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    LISTING_DATUM]]]]]
                                                                    adatum_l_635]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER]]]]
                                                                    adatum_l_634]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    LISTING_DATUM]]]]]]]
                                                                    adatum_l_633]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    LISTING_DATUM]]]]]]]]
                                                                    adatum_l_632]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    LISTING_DATUM]]]]]]]]]
                                                                    adatum_l_631]])
                                                                    [(force
                                                                    (builtin mkCons))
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
                                                                    LISTING_DATUM]]]]]]]]]]
                                                                    adatum_nil_617]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_581
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_580]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_578]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_579
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_578]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_577]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_576]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_575]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_574]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_573]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_595]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_572]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_571]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_570]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_602]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_600]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_606]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]])]))
                                                                    [(lam pair_561
                                                                    [(lam txfields_555
                                                                    [(lam tl_556
                                                                    [(lam tl_557
                                                                    [(lam cto_outs_d_510
                                                                    [(lam cto_outs_l_511
                                                                    [(lam cto_walker_512
                                                                    [cto_walker_512
                                                                    cto_outs_l_511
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
                                                                    (lam cto_self_513
                                                                    (lam cto_lst_514
                                                                    (lam cto_acc_515
                                                                    [(lam cto_empty_529
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_529
                                                                    (delay
                                                                    cto_acc_515)
                                                                    (delay
                                                                    [(lam cto_head_518
                                                                    [(lam pair_550
                                                                    [(lam cto_toflds_519
                                                                    [(lam cto_addr_520
                                                                    [(lam pair_546
                                                                    [(lam cto_aflds_521
                                                                    [(lam cto_cred_522
                                                                    [(lam cto_cpair_523
                                                                    [(lam cto_ctag_524
                                                                    [(lam cto_isscr_530
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_530
                                                                    (delay
                                                                    [(lam cto_cflds_525
                                                                    [(lam cto_hash_526
                                                                    [(lam cto_hashe_531
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_531
                                                                    (delay
                                                                    [(lam cto_acc1_527
                                                                    [(lam cto_tail_528
                                                                    [cto_self_513
                                                                    cto_tail_528
                                                                    cto_acc1_527])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_514]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_515
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_528
                                                                    [cto_self_513
                                                                    cto_tail_528
                                                                    cto_acc_515])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_514]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_526
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_525]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_523]])
                                                                    (delay
                                                                    [(lam cto_tail_528
                                                                    [cto_self_513
                                                                    cto_tail_528
                                                                    cto_acc_515])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_514]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_524
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_523]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_522]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_546]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_520]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_519]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_550]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_518]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_514]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_514]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_510]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_557]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_556]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_561]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]]])
                                                                   [(lam pair_507
                                                                    [(lam txfields_489
                                                                    [(lam tl_490
                                                                    [(lam tl_491
                                                                    [(lam tl_492
                                                                    [(lam tl_493
                                                                    [(lam tl_494
                                                                    [(lam tl_495
                                                                    [(lam tl_496
                                                                    [(lam tl_497
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_479
                                                                    [check_sig_479
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM]]]])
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
                                                                    (lam sigs_477
                                                                    (lam pkh_478
                                                                    [(lam empty_481
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_481
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_483
                                                                    [(lam match_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_485
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_487
                                                                    [self
                                                                    rest_487
                                                                    pkh_478])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_477]])]))
                                                                    [(builtin equalsData)
                                                                    sig_483
                                                                    pkh_478]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_477]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_477]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_497]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_496]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_495]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_494]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_493]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_492]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_491]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_490]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_489]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_507]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_CONTEXT]]])
                                                               (delay (error))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababababcafe1111)]])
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