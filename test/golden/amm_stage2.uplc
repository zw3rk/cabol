(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam AMM_CONTEXT
           [(lam v3_ctx_tail1
              [(lam AMM_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam AMM_DATUM
                                            [(lam POOL_SCRIPT
                                               [(lam WS_X_int_1
                                                  [(lam WS_Y_int_3
                                                     [(lam WS_DX_int_5
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam gt_result_11
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   gt_result_11
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(builtin lessThanInteger)
                                                                (con integer 0)
                                                                WS_DX_int_5]]
                                                            (delay (error))
                                                            (delay
                                                              [(lam WS_DX_FEE
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_72
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_72
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AMM_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam WS_NUM
                                                                    [(lam WS_DEN
                                                                    [(lam WS_DY
                                                                    [(lam WS_X_NEW
                                                                    [(lam WS_Y_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_75_int_78
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY
                                                                    y_75_int_78])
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
                                                                    AMM_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_K_OLD
                                                                    [(lam WS_K_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_K_NEW
                                                                    WS_K_OLD]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_131
                                                                    [(lam txfields_125
                                                                    [(lam tl_126
                                                                    [(lam tl_127
                                                                    [(lam ash_outs_d_93
                                                                    [(lam ash_outs_l_94
                                                                    [(lam tl_121
                                                                    [(lam ash_out_95
                                                                    [(lam pair_118
                                                                    [(lam ash_out_fields_96
                                                                    [(lam ash_addr_97
                                                                    [(lam ash_addr_pair_98
                                                                    [(lam ash_addr_fields_99
                                                                    [(lam ash_pc_100
                                                                    [(lam ash_pc_pair_101
                                                                    [(lam ash_pc_tag_102
                                                                    [(lam ash_is_script_105
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_105
                                                                    (delay
                                                                    [(lam ash_pc_fields_103
                                                                    [(lam ash_hash_104
                                                                    [(lam ash_hash_eq_106
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_106
                                                                    (delay
                                                                    [(lam voa_pol_d_134
                                                                    [(lam voa_name_d_135
                                                                    [(lam pair_191
                                                                    [(lam txfields_185
                                                                    [(lam tl_186
                                                                    [(lam tl_187
                                                                    [(lam voa_outs_d_136
                                                                    [(lam voa_outs_l_137
                                                                    [(lam tl_181
                                                                    [(lam voa_out_138
                                                                    [(lam pair_178
                                                                    [(lam voa_out_fields_139
                                                                    [(lam tl_175
                                                                    [(lam voa_out_value_140
                                                                    [(lam voa_outer_p_141
                                                                    [(lam WS_CHK_A
                                                                    [(lam voa_pol_d_196
                                                                    [(lam voa_name_d_197
                                                                    [(lam pair_253
                                                                    [(lam txfields_247
                                                                    [(lam tl_248
                                                                    [(lam tl_249
                                                                    [(lam voa_outs_d_198
                                                                    [(lam voa_outs_l_199
                                                                    [(lam tl_243
                                                                    [(lam voa_out_200
                                                                    [(lam pair_240
                                                                    [(lam voa_out_fields_201
                                                                    [(lam tl_237
                                                                    [(lam voa_out_value_202
                                                                    [(lam voa_outer_p_203
                                                                    [(lam WS_CHK_B
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_262
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_262
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_A
                                                                    WS_X_NEW]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_267
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_267
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_B
                                                                    WS_Y_NEW]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam adatum_a_d_268
                                                                    [(lam adatum_b_d_269
                                                                    [(lam adatum_nil_270
                                                                    [(lam adatum_b_l_271
                                                                    [(lam adatum_l_272
                                                                    [(lam adatum_exp_274
                                                                    [(lam pair_307
                                                                    [(lam txfields_301
                                                                    [(lam tl_302
                                                                    [(lam tl_303
                                                                    [(lam outputs_d_276
                                                                    [(lam outputs_l_277
                                                                    [(lam tl_297
                                                                    [(lam txout_278
                                                                    [(lam pair_294
                                                                    [(lam outfields_279
                                                                    [(lam tl_289
                                                                    [(lam tl_290
                                                                    [(lam outdatum_280
                                                                    [(lam dpair_281
                                                                    [(lam dfields_282
                                                                    [(lam adatum_283
                                                                    [(lam eq_284
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_284
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_283
                                                                    adatum_exp_274]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_282]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_281]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_280]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_290]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_289]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_279]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_294]])
                                                                    [(builtin unConstrData)
                                                                    txout_278]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_297]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outputs_l_277]])
                                                                    [(builtin unListData)
                                                                    outputs_d_276]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_303]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_302]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_301]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_307]])
                                                                    [(builtin unConstrData)
                                                                    AMM_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_272]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_a_d_268
                                                                    adatum_b_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_b_d_269
                                                                    adatum_nil_270]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_Y_NEW]])
                                                                    [(builtin iData)
                                                                    WS_X_NEW]])]))]))
                                                                    [(lam lookup_fn_223
                                                                    [lookup_fn_223
                                                                    voa_outer_p_203])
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
                                                                    (lam lookup_lst_224
                                                                    [(lam lookup_empty_225
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_225
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_226
                                                                    [(lam lookup_key_227
                                                                    [(lam lookup_match_228
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_228
                                                                    (delay
                                                                    [(lam voa_inner_m_204
                                                                    [(lam voa_inner_p_205
                                                                    [(lam lookup_fn_209
                                                                    [lookup_fn_209
                                                                    voa_inner_p_205])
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
                                                                    (lam lookup_lst_210
                                                                    [(lam lookup_empty_211
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_211
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_212
                                                                    [(lam lookup_key_213
                                                                    [(lam lookup_match_214
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_214
                                                                    (delay
                                                                    [(lam voa_amount_d_206
                                                                    [(builtin unIData)
                                                                    voa_amount_d_206])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_212]])
                                                                    (delay
                                                                    [(lam lookup_tail_215
                                                                    [lookup_self
                                                                    lookup_tail_215])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_210]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_213
                                                                    voa_name_d_197]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_210]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_210]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_204]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_226]])
                                                                    (delay
                                                                    [(lam lookup_tail_229
                                                                    [lookup_self
                                                                    lookup_tail_229])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_224]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_227
                                                                    voa_pol_d_196]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_226]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_224]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_224]]))]]])
                                                                    [(builtin unMapData)
                                                                    voa_out_value_202]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_out_fields_201]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_240]])
                                                                    [(builtin unConstrData)
                                                                    voa_out_200]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_243]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_outs_l_199]])
                                                                    [(builtin unListData)
                                                                    voa_outs_d_198]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_249]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_248]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_253]])
                                                                    [(builtin unConstrData)
                                                                    AMM_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #4242)]])
                                                                    [(lam lookup_fn_161
                                                                    [lookup_fn_161
                                                                    voa_outer_p_141])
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
                                                                    (lam lookup_lst_162
                                                                    [(lam lookup_empty_163
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_163
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_164
                                                                    [(lam lookup_key_165
                                                                    [(lam lookup_match_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_166
                                                                    (delay
                                                                    [(lam voa_inner_m_142
                                                                    [(lam voa_inner_p_143
                                                                    [(lam lookup_fn_147
                                                                    [lookup_fn_147
                                                                    voa_inner_p_143])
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
                                                                    (lam lookup_lst_148
                                                                    [(lam lookup_empty_149
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_149
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_150
                                                                    [(lam lookup_key_151
                                                                    [(lam lookup_match_152
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_152
                                                                    (delay
                                                                    [(lam voa_amount_d_144
                                                                    [(builtin unIData)
                                                                    voa_amount_d_144])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_150]])
                                                                    (delay
                                                                    [(lam lookup_tail_153
                                                                    [lookup_self
                                                                    lookup_tail_153])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_148]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_151
                                                                    voa_name_d_135]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_150]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_148]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_148]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_142]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_164]])
                                                                    (delay
                                                                    [(lam lookup_tail_167
                                                                    [lookup_self
                                                                    lookup_tail_167])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_162]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_165
                                                                    voa_pol_d_134]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_164]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_162]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_162]]))]]])
                                                                    [(builtin unMapData)
                                                                    voa_out_value_140]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_175]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_out_fields_139]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_178]])
                                                                    [(builtin unConstrData)
                                                                    voa_out_138]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_181]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_outs_l_137]])
                                                                    [(builtin unListData)
                                                                    voa_outs_d_136]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_187]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_186]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_185]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_191]])
                                                                    [(builtin unConstrData)
                                                                    AMM_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_104
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_103]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_101]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_102
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_101]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_100]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_99]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_98]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_97]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_96]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_118]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_95]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_121]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ash_outs_l_94]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_93]])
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
                                                                    AMM_CONTEXT]])]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW
                                                                    WS_Y_NEW]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    WS_Y_int_3]])]))
                                                                    [(builtin subtractInteger)
                                                                    WS_Y_int_3
                                                                    WS_DY]])
                                                                    [(builtin addInteger)
                                                                    WS_X_int_1
                                                                    WS_DX_int_5]])
                                                                    [(builtin divideInteger)
                                                                    WS_NUM
                                                                    WS_DEN]])
                                                                    [(lam x_50
                                                                    [(builtin addInteger)
                                                                    x_50
                                                                    WS_DX_FEE])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    (con integer 1000)]]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_int_3
                                                                    WS_DX_FEE]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_43
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_43
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AMM_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam WS_NUM
                                                                    [(lam WS_DEN
                                                                    [(lam WS_DY
                                                                    [(lam WS_Y_NEW
                                                                    [(lam WS_X_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_75_int_78
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY
                                                                    y_75_int_78])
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
                                                                    AMM_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_K_OLD
                                                                    [(lam WS_K_NEW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_K_NEW
                                                                    WS_K_OLD]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_131
                                                                    [(lam txfields_125
                                                                    [(lam tl_126
                                                                    [(lam tl_127
                                                                    [(lam ash_outs_d_93
                                                                    [(lam ash_outs_l_94
                                                                    [(lam tl_121
                                                                    [(lam ash_out_95
                                                                    [(lam pair_118
                                                                    [(lam ash_out_fields_96
                                                                    [(lam ash_addr_97
                                                                    [(lam ash_addr_pair_98
                                                                    [(lam ash_addr_fields_99
                                                                    [(lam ash_pc_100
                                                                    [(lam ash_pc_pair_101
                                                                    [(lam ash_pc_tag_102
                                                                    [(lam ash_is_script_105
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_105
                                                                    (delay
                                                                    [(lam ash_pc_fields_103
                                                                    [(lam ash_hash_104
                                                                    [(lam ash_hash_eq_106
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_106
                                                                    (delay
                                                                    [(lam voa_pol_d_134
                                                                    [(lam voa_name_d_135
                                                                    [(lam pair_191
                                                                    [(lam txfields_185
                                                                    [(lam tl_186
                                                                    [(lam tl_187
                                                                    [(lam voa_outs_d_136
                                                                    [(lam voa_outs_l_137
                                                                    [(lam tl_181
                                                                    [(lam voa_out_138
                                                                    [(lam pair_178
                                                                    [(lam voa_out_fields_139
                                                                    [(lam tl_175
                                                                    [(lam voa_out_value_140
                                                                    [(lam voa_outer_p_141
                                                                    [(lam WS_CHK_A
                                                                    [(lam voa_pol_d_196
                                                                    [(lam voa_name_d_197
                                                                    [(lam pair_253
                                                                    [(lam txfields_247
                                                                    [(lam tl_248
                                                                    [(lam tl_249
                                                                    [(lam voa_outs_d_198
                                                                    [(lam voa_outs_l_199
                                                                    [(lam tl_243
                                                                    [(lam voa_out_200
                                                                    [(lam pair_240
                                                                    [(lam voa_out_fields_201
                                                                    [(lam tl_237
                                                                    [(lam voa_out_value_202
                                                                    [(lam voa_outer_p_203
                                                                    [(lam WS_CHK_B
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_262
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_262
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_A
                                                                    WS_X_NEW]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_267
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_267
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_B
                                                                    WS_Y_NEW]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam adatum_a_d_268
                                                                    [(lam adatum_b_d_269
                                                                    [(lam adatum_nil_270
                                                                    [(lam adatum_b_l_271
                                                                    [(lam adatum_l_272
                                                                    [(lam adatum_exp_274
                                                                    [(lam pair_307
                                                                    [(lam txfields_301
                                                                    [(lam tl_302
                                                                    [(lam tl_303
                                                                    [(lam outputs_d_276
                                                                    [(lam outputs_l_277
                                                                    [(lam tl_297
                                                                    [(lam txout_278
                                                                    [(lam pair_294
                                                                    [(lam outfields_279
                                                                    [(lam tl_289
                                                                    [(lam tl_290
                                                                    [(lam outdatum_280
                                                                    [(lam dpair_281
                                                                    [(lam dfields_282
                                                                    [(lam adatum_283
                                                                    [(lam eq_284
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_284
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_283
                                                                    adatum_exp_274]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_282]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_281]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_280]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_290]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_289]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_279]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_294]])
                                                                    [(builtin unConstrData)
                                                                    txout_278]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_297]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outputs_l_277]])
                                                                    [(builtin unListData)
                                                                    outputs_d_276]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_303]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_302]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_301]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_307]])
                                                                    [(builtin unConstrData)
                                                                    AMM_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_272]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_a_d_268
                                                                    adatum_b_l_271]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_b_d_269
                                                                    adatum_nil_270]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_Y_NEW]])
                                                                    [(builtin iData)
                                                                    WS_X_NEW]])]))]))
                                                                    [(lam lookup_fn_223
                                                                    [lookup_fn_223
                                                                    voa_outer_p_203])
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
                                                                    (lam lookup_lst_224
                                                                    [(lam lookup_empty_225
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_225
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_226
                                                                    [(lam lookup_key_227
                                                                    [(lam lookup_match_228
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_228
                                                                    (delay
                                                                    [(lam voa_inner_m_204
                                                                    [(lam voa_inner_p_205
                                                                    [(lam lookup_fn_209
                                                                    [lookup_fn_209
                                                                    voa_inner_p_205])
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
                                                                    (lam lookup_lst_210
                                                                    [(lam lookup_empty_211
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_211
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_212
                                                                    [(lam lookup_key_213
                                                                    [(lam lookup_match_214
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_214
                                                                    (delay
                                                                    [(lam voa_amount_d_206
                                                                    [(builtin unIData)
                                                                    voa_amount_d_206])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_212]])
                                                                    (delay
                                                                    [(lam lookup_tail_215
                                                                    [lookup_self
                                                                    lookup_tail_215])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_210]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_213
                                                                    voa_name_d_197]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_210]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_210]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_204]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_226]])
                                                                    (delay
                                                                    [(lam lookup_tail_229
                                                                    [lookup_self
                                                                    lookup_tail_229])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_224]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_227
                                                                    voa_pol_d_196]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_226]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_224]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_224]]))]]])
                                                                    [(builtin unMapData)
                                                                    voa_out_value_202]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_out_fields_201]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_240]])
                                                                    [(builtin unConstrData)
                                                                    voa_out_200]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_243]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_outs_l_199]])
                                                                    [(builtin unListData)
                                                                    voa_outs_d_198]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_249]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_248]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_253]])
                                                                    [(builtin unConstrData)
                                                                    AMM_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #4242)]])
                                                                    [(lam lookup_fn_161
                                                                    [lookup_fn_161
                                                                    voa_outer_p_141])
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
                                                                    (lam lookup_lst_162
                                                                    [(lam lookup_empty_163
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_163
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_164
                                                                    [(lam lookup_key_165
                                                                    [(lam lookup_match_166
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_166
                                                                    (delay
                                                                    [(lam voa_inner_m_142
                                                                    [(lam voa_inner_p_143
                                                                    [(lam lookup_fn_147
                                                                    [lookup_fn_147
                                                                    voa_inner_p_143])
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
                                                                    (lam lookup_lst_148
                                                                    [(lam lookup_empty_149
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_149
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_150
                                                                    [(lam lookup_key_151
                                                                    [(lam lookup_match_152
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_152
                                                                    (delay
                                                                    [(lam voa_amount_d_144
                                                                    [(builtin unIData)
                                                                    voa_amount_d_144])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_150]])
                                                                    (delay
                                                                    [(lam lookup_tail_153
                                                                    [lookup_self
                                                                    lookup_tail_153])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_148]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_151
                                                                    voa_name_d_135]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_150]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_148]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_148]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_142]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_164]])
                                                                    (delay
                                                                    [(lam lookup_tail_167
                                                                    [lookup_self
                                                                    lookup_tail_167])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_162]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_165
                                                                    voa_pol_d_134]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_164]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_162]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_162]]))]]])
                                                                    [(builtin unMapData)
                                                                    voa_out_value_140]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_175]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_out_fields_139]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_178]])
                                                                    [(builtin unConstrData)
                                                                    voa_out_138]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_181]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_outs_l_137]])
                                                                    [(builtin unListData)
                                                                    voa_outs_d_136]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_187]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_186]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_185]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_191]])
                                                                    [(builtin unConstrData)
                                                                    AMM_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_104
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_103]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_101]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_102
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_101]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_100]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_99]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_98]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_97]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_96]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_118]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_95]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_121]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ash_outs_l_94]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_93]])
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
                                                                    AMM_CONTEXT]])]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW
                                                                    WS_Y_NEW]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    WS_Y_int_3]])]))
                                                                    [(builtin subtractInteger)
                                                                    WS_X_int_1
                                                                    WS_DY]])
                                                                    [(builtin addInteger)
                                                                    WS_Y_int_3
                                                                    WS_DX_int_5]])
                                                                    [(builtin divideInteger)
                                                                    WS_NUM
                                                                    WS_DEN]])
                                                                    [(lam x_21
                                                                    [(builtin addInteger)
                                                                    x_21
                                                                    WS_DX_FEE])
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_int_3
                                                                    (con integer 1000)]]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_int_1
                                                                    WS_DX_FEE]])
                                                                    (delay
                                                                    (error))]))]))
                                                                [(builtin multiplyInteger)
                                                                  WS_DX_int_5
                                                                  (con integer 997)]])]))
                                                       [(builtin unIData)
                                                         [(force
                                                            (builtin headList))
                                                           [(force
                                                              (builtin tailList))
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               [(builtin unConstrData)
                                                                 AMM_REDEEMER]]]]]])
                                                    [(builtin unIData)
                                                      [(force
                                                         (builtin headList))
                                                        [(force
                                                           (builtin tailList))
                                                          [(force
                                                             (force
                                                               (builtin sndPair)))
                                                            [(builtin unConstrData)
                                                              AMM_DATUM]]]]]])
                                                 [(builtin unIData)
                                                   [(force (builtin headList))
                                                     [(force
                                                        (force
                                                          (builtin sndPair)))
                                                       [(builtin unConstrData)
                                                         AMM_DATUM]]]]])
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababababababababab)]])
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