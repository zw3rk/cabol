(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam POOL_CONTEXT
           [(lam v3_ctx_tail1
              [(lam POOL_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam POOL_DATUM
                                            [(lam POOL_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam x_92_int_96
                                                      [(lam gt_result_97
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             gt_result_97
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))]))
                                                        [(builtin lessThanInteger)
                                                          (con integer 0)
                                                          x_92_int_96]])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (builtin tailList))
                                                           [(force
                                                              (force
                                                                (builtin sndPair)))
                                                             [(builtin unConstrData)
                                                               POOL_REDEEMER]]]]]]
                                                   (delay (error))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_107
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_107
                                                              (con integer 0)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   POOL_REDEEMER]]]]]
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_1_int_5
                                                                  [(lam y_2_int_6
                                                                    [(builtin lessThanInteger)
                                                                    y_2_int_6
                                                                    x_1_int_5])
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
                                                                    POOL_DATUM]]]]]]])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_9_int_13
                                                                    [(builtin lessThanInteger)
                                                                    x_9_int_13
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
                                                                    POOL_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_FEE_LHS
                                                                    [(lam WS_FEE_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_33
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_33
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_FEE_LHS
                                                                    WS_FEE_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_167
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_167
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
                                                                    [(lam pair_205
                                                                    [(lam txfields_199
                                                                    [(lam tl_200
                                                                    [(lam tl_201
                                                                    [(lam ash_outs_d_169
                                                                    [(lam ash_outs_l_170
                                                                    [(lam ash_out_171
                                                                    [(lam pair_194
                                                                    [(lam ash_out_fields_172
                                                                    [(lam ash_addr_173
                                                                    [(lam ash_addr_pair_174
                                                                    [(lam ash_addr_fields_175
                                                                    [(lam ash_pc_176
                                                                    [(lam ash_pc_pair_177
                                                                    [(lam ash_pc_tag_178
                                                                    [(lam ash_is_script_181
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_181
                                                                    (delay
                                                                    [(lam ash_pc_fields_179
                                                                    [(lam ash_hash_180
                                                                    [(lam ash_hash_eq_182
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_182
                                                                    (delay
                                                                    [(lam adatum_f_224
                                                                    [(lam adatum_nil_216
                                                                    [(lam adatum_l_225
                                                                    [(lam adatum_l_226
                                                                    [(lam adatum_l_227
                                                                    [(lam adatum_exp_219
                                                                    [(lam pair_247
                                                                    [(lam txfields_241
                                                                    [(lam tl_242
                                                                    [(lam tl_243
                                                                    [(lam outputs_d_208
                                                                    [(lam outputs_l_209
                                                                    [(lam txout_210
                                                                    [(lam pair_236
                                                                    [(lam outfields_211
                                                                    [(lam tl_231
                                                                    [(lam tl_232
                                                                    [(lam outdatum_212
                                                                    [(lam dpair_213
                                                                    [(lam dfields_214
                                                                    [(lam adatum_215
                                                                    [(lam eq_220
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_220
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_359
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_LOVELACE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam sov_policy_b_268
                                                                    [(lam sov_name_b_269
                                                                    [(lam pair_352
                                                                    [(lam txfields_346
                                                                    [(lam tl_347
                                                                    [(lam tl_348
                                                                    [(lam sov_outs_d_260
                                                                    [(lam sov_outs_l_261
                                                                    [(lam sov_walker_262
                                                                    [sov_walker_262
                                                                    sov_outs_l_261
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
                                                                    (lam sov_self_263
                                                                    (lam sov_lst_264
                                                                    (lam sov_acc_265
                                                                    [(lam sov_empty_284
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_284
                                                                    (delay
                                                                    sov_acc_265)
                                                                    (delay
                                                                    [(lam sov_head_270
                                                                    [(lam pair_341
                                                                    [(lam sov_toflds_271
                                                                    [(lam sov_addr_272
                                                                    [(lam pair_337
                                                                    [(lam sov_aflds_273
                                                                    [(lam sov_cred_274
                                                                    [(lam sov_cpair_275
                                                                    [(lam sov_ctag_276
                                                                    [(lam sov_isscr_285
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_285
                                                                    (delay
                                                                    [(lam sov_cflds_277
                                                                    [(lam sov_ahash_278
                                                                    [(lam sov_hashe_286
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_286
                                                                    (delay
                                                                    [(lam tl_327
                                                                    [(lam sov_val_279
                                                                    [(lam sov_outer_280
                                                                    [(lam sov_amt_281
                                                                    [(lam sov_acc1_282
                                                                    [(lam sov_tail_283
                                                                    [sov_self_263
                                                                    sov_tail_283
                                                                    sov_acc1_282])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_264]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_265
                                                                    sov_amt_281]])
                                                                    [(lam lookup_fn_313
                                                                    [lookup_fn_313
                                                                    sov_outer_280])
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
                                                                    (lam lookup_lst_314
                                                                    [(lam lookup_empty_315
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_315
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_316
                                                                    [(lam lookup_key_317
                                                                    [(lam lookup_match_318
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_318
                                                                    (delay
                                                                    [(lam voa_inner_m_294
                                                                    [(lam voa_inner_p_295
                                                                    [(lam lookup_fn_299
                                                                    [lookup_fn_299
                                                                    voa_inner_p_295])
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
                                                                    (lam lookup_lst_300
                                                                    [(lam lookup_empty_301
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_301
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_302
                                                                    [(lam lookup_key_303
                                                                    [(lam lookup_match_304
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_304
                                                                    (delay
                                                                    [(lam voa_amount_d_296
                                                                    [(builtin unIData)
                                                                    voa_amount_d_296])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_302]])
                                                                    (delay
                                                                    [(lam lookup_tail_305
                                                                    [lookup_self
                                                                    lookup_tail_305])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_300]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_303
                                                                    sov_name_b_269]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_302]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_300]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_300]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_294]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_316]])
                                                                    (delay
                                                                    [(lam lookup_tail_319
                                                                    [lookup_self
                                                                    lookup_tail_319])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_314]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_317
                                                                    sov_policy_b_268]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_316]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_314]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_314]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_279]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_327]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_271]])
                                                                    (delay
                                                                    [(lam sov_tail_283
                                                                    [sov_self_263
                                                                    sov_tail_283
                                                                    sov_acc_265])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_264]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_278
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_277]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_275]])
                                                                    (delay
                                                                    [(lam sov_tail_283
                                                                    [sov_self_263
                                                                    sov_tail_283
                                                                    sov_acc_265])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_264]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_276
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_275]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_274]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_273]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_337]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_272]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_271]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_341]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_270]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_264]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_264]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_260]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_348]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_347]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_346]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_352]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_215
                                                                    adatum_exp_219]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_214]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_213]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_232]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_231]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_236]])
                                                                    [(builtin unConstrData)
                                                                    txout_210]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_209]])
                                                                    [(builtin unListData)
                                                                    outputs_d_208]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_243]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_242]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_241]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_247]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_227]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_226]])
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
                                                                    POOL_DATUM]]]]
                                                                    adatum_l_225]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_224
                                                                    adatum_nil_216]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_180
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_179]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_177]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_178
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_177]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_176]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_175]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_174]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_173]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_172]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_194]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_171]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_170]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_169]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_201]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_200]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_199]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_205]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_160
                                                                    [(lam txfields_154
                                                                    [(lam tl_155
                                                                    [(lam tl_156
                                                                    [(lam cto_outs_d_109
                                                                    [(lam cto_outs_l_110
                                                                    [(lam cto_walker_111
                                                                    [cto_walker_111
                                                                    cto_outs_l_110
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
                                                                    (lam cto_self_112
                                                                    (lam cto_lst_113
                                                                    (lam cto_acc_114
                                                                    [(lam cto_empty_128
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_128
                                                                    (delay
                                                                    cto_acc_114)
                                                                    (delay
                                                                    [(lam cto_head_117
                                                                    [(lam pair_149
                                                                    [(lam cto_toflds_118
                                                                    [(lam cto_addr_119
                                                                    [(lam pair_145
                                                                    [(lam cto_aflds_120
                                                                    [(lam cto_cred_121
                                                                    [(lam cto_cpair_122
                                                                    [(lam cto_ctag_123
                                                                    [(lam cto_isscr_129
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_129
                                                                    (delay
                                                                    [(lam cto_cflds_124
                                                                    [(lam cto_hash_125
                                                                    [(lam cto_hashe_130
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_130
                                                                    (delay
                                                                    [(lam cto_acc1_126
                                                                    [(lam cto_tail_127
                                                                    [cto_self_112
                                                                    cto_tail_127
                                                                    cto_acc1_126])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_113]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_114
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_127
                                                                    [cto_self_112
                                                                    cto_tail_127
                                                                    cto_acc_114])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_113]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_125
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_124]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_122]])
                                                                    (delay
                                                                    [(lam cto_tail_127
                                                                    [cto_self_112
                                                                    cto_tail_127
                                                                    cto_acc_114])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_113]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_123
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_122]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_121]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_120]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_145]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_119]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_118]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_149]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_117]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_113]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_113]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_109]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_156]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_155]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_160]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]])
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
                                                                    POOL_DATUM]]]]]]]])]))
                                                                    [(lam x_22_int_25
                                                                    [(lam y_23_int_26
                                                                    [(builtin multiplyInteger)
                                                                    x_22_int_25
                                                                    y_23_int_26])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]])
                                                                    [(lam x_16_int_19
                                                                    [(builtin multiplyInteger)
                                                                    x_16_int_19
                                                                    (con integer 10000)])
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
                                                                    POOL_REDEEMER]]]]]]]])]))]))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_102
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_102
                                                                    (con integer 1)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]
                                                               (delay
                                                                 [(lam ignore_91
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_75_int_79
                                                                    [(lam y_76_int_80
                                                                    [(builtin lessThanInteger)
                                                                    y_76_int_80
                                                                    x_75_int_79])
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
                                                                    POOL_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_167
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_167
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
                                                                    [(lam pair_205
                                                                    [(lam txfields_199
                                                                    [(lam tl_200
                                                                    [(lam tl_201
                                                                    [(lam ash_outs_d_169
                                                                    [(lam ash_outs_l_170
                                                                    [(lam ash_out_171
                                                                    [(lam pair_194
                                                                    [(lam ash_out_fields_172
                                                                    [(lam ash_addr_173
                                                                    [(lam ash_addr_pair_174
                                                                    [(lam ash_addr_fields_175
                                                                    [(lam ash_pc_176
                                                                    [(lam ash_pc_pair_177
                                                                    [(lam ash_pc_tag_178
                                                                    [(lam ash_is_script_181
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_181
                                                                    (delay
                                                                    [(lam ash_pc_fields_179
                                                                    [(lam ash_hash_180
                                                                    [(lam ash_hash_eq_182
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_182
                                                                    (delay
                                                                    [(lam adatum_f_224
                                                                    [(lam adatum_nil_216
                                                                    [(lam adatum_l_225
                                                                    [(lam adatum_l_226
                                                                    [(lam adatum_l_227
                                                                    [(lam adatum_exp_219
                                                                    [(lam pair_247
                                                                    [(lam txfields_241
                                                                    [(lam tl_242
                                                                    [(lam tl_243
                                                                    [(lam outputs_d_208
                                                                    [(lam outputs_l_209
                                                                    [(lam txout_210
                                                                    [(lam pair_236
                                                                    [(lam outfields_211
                                                                    [(lam tl_231
                                                                    [(lam tl_232
                                                                    [(lam outdatum_212
                                                                    [(lam dpair_213
                                                                    [(lam dfields_214
                                                                    [(lam adatum_215
                                                                    [(lam eq_220
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_220
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_359
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_LOVELACE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam sov_policy_b_268
                                                                    [(lam sov_name_b_269
                                                                    [(lam pair_352
                                                                    [(lam txfields_346
                                                                    [(lam tl_347
                                                                    [(lam tl_348
                                                                    [(lam sov_outs_d_260
                                                                    [(lam sov_outs_l_261
                                                                    [(lam sov_walker_262
                                                                    [sov_walker_262
                                                                    sov_outs_l_261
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
                                                                    (lam sov_self_263
                                                                    (lam sov_lst_264
                                                                    (lam sov_acc_265
                                                                    [(lam sov_empty_284
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_284
                                                                    (delay
                                                                    sov_acc_265)
                                                                    (delay
                                                                    [(lam sov_head_270
                                                                    [(lam pair_341
                                                                    [(lam sov_toflds_271
                                                                    [(lam sov_addr_272
                                                                    [(lam pair_337
                                                                    [(lam sov_aflds_273
                                                                    [(lam sov_cred_274
                                                                    [(lam sov_cpair_275
                                                                    [(lam sov_ctag_276
                                                                    [(lam sov_isscr_285
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_285
                                                                    (delay
                                                                    [(lam sov_cflds_277
                                                                    [(lam sov_ahash_278
                                                                    [(lam sov_hashe_286
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_286
                                                                    (delay
                                                                    [(lam tl_327
                                                                    [(lam sov_val_279
                                                                    [(lam sov_outer_280
                                                                    [(lam sov_amt_281
                                                                    [(lam sov_acc1_282
                                                                    [(lam sov_tail_283
                                                                    [sov_self_263
                                                                    sov_tail_283
                                                                    sov_acc1_282])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_264]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_265
                                                                    sov_amt_281]])
                                                                    [(lam lookup_fn_313
                                                                    [lookup_fn_313
                                                                    sov_outer_280])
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
                                                                    (lam lookup_lst_314
                                                                    [(lam lookup_empty_315
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_315
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_316
                                                                    [(lam lookup_key_317
                                                                    [(lam lookup_match_318
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_318
                                                                    (delay
                                                                    [(lam voa_inner_m_294
                                                                    [(lam voa_inner_p_295
                                                                    [(lam lookup_fn_299
                                                                    [lookup_fn_299
                                                                    voa_inner_p_295])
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
                                                                    (lam lookup_lst_300
                                                                    [(lam lookup_empty_301
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_301
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_302
                                                                    [(lam lookup_key_303
                                                                    [(lam lookup_match_304
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_304
                                                                    (delay
                                                                    [(lam voa_amount_d_296
                                                                    [(builtin unIData)
                                                                    voa_amount_d_296])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_302]])
                                                                    (delay
                                                                    [(lam lookup_tail_305
                                                                    [lookup_self
                                                                    lookup_tail_305])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_300]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_303
                                                                    sov_name_b_269]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_302]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_300]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_300]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_294]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_316]])
                                                                    (delay
                                                                    [(lam lookup_tail_319
                                                                    [lookup_self
                                                                    lookup_tail_319])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_314]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_317
                                                                    sov_policy_b_268]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_316]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_314]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_314]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_279]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_327]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_271]])
                                                                    (delay
                                                                    [(lam sov_tail_283
                                                                    [sov_self_263
                                                                    sov_tail_283
                                                                    sov_acc_265])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_264]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_278
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_277]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_275]])
                                                                    (delay
                                                                    [(lam sov_tail_283
                                                                    [sov_self_263
                                                                    sov_tail_283
                                                                    sov_acc_265])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_264]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_276
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_275]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_274]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_273]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_337]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_272]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_271]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_341]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_270]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_264]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_264]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_260]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_348]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_347]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_346]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_352]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_215
                                                                    adatum_exp_219]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_214]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_213]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_232]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_231]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_211]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_236]])
                                                                    [(builtin unConstrData)
                                                                    txout_210]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_209]])
                                                                    [(builtin unListData)
                                                                    outputs_d_208]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_243]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_242]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_241]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_247]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_227]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_226]])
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
                                                                    POOL_DATUM]]]]
                                                                    adatum_l_225]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_224
                                                                    adatum_nil_216]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_180
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_179]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_177]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_178
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_177]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_176]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_175]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_174]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_173]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_172]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_194]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_171]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_170]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_169]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_201]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_200]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_199]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_205]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_160
                                                                    [(lam txfields_154
                                                                    [(lam tl_155
                                                                    [(lam tl_156
                                                                    [(lam cto_outs_d_109
                                                                    [(lam cto_outs_l_110
                                                                    [(lam cto_walker_111
                                                                    [cto_walker_111
                                                                    cto_outs_l_110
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
                                                                    (lam cto_self_112
                                                                    (lam cto_lst_113
                                                                    (lam cto_acc_114
                                                                    [(lam cto_empty_128
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_128
                                                                    (delay
                                                                    cto_acc_114)
                                                                    (delay
                                                                    [(lam cto_head_117
                                                                    [(lam pair_149
                                                                    [(lam cto_toflds_118
                                                                    [(lam cto_addr_119
                                                                    [(lam pair_145
                                                                    [(lam cto_aflds_120
                                                                    [(lam cto_cred_121
                                                                    [(lam cto_cpair_122
                                                                    [(lam cto_ctag_123
                                                                    [(lam cto_isscr_129
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_129
                                                                    (delay
                                                                    [(lam cto_cflds_124
                                                                    [(lam cto_hash_125
                                                                    [(lam cto_hashe_130
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_130
                                                                    (delay
                                                                    [(lam cto_acc1_126
                                                                    [(lam cto_tail_127
                                                                    [cto_self_112
                                                                    cto_tail_127
                                                                    cto_acc1_126])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_113]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_114
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_127
                                                                    [cto_self_112
                                                                    cto_tail_127
                                                                    cto_acc_114])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_113]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_125
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_124]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_122]])
                                                                    (delay
                                                                    [(lam cto_tail_127
                                                                    [cto_self_112
                                                                    cto_tail_127
                                                                    cto_acc_114])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_113]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_123
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_122]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_121]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_120]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_145]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_119]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_118]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_149]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_117]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_113]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_113]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_109]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_156]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_155]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_160]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam x_84_int_87
                                                                    [(lam y_85_int_88
                                                                    [(builtin subtractInteger)
                                                                    x_84_int_87
                                                                    y_85_int_88])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]])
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
                                                                    POOL_DATUM]]]]]]]])]))
                                                                   [(lam pair_72
                                                                    [(lam txfields_54
                                                                    [(lam tl_55
                                                                    [(lam tl_56
                                                                    [(lam tl_57
                                                                    [(lam tl_58
                                                                    [(lam tl_59
                                                                    [(lam tl_60
                                                                    [(lam tl_61
                                                                    [(lam tl_62
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_44
                                                                    [check_sig_44
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]])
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
                                                                    (lam sigs_42
                                                                    (lam pkh_43
                                                                    [(lam empty_46
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_46
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_48
                                                                    [(lam match_50
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_50
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_52
                                                                    [self
                                                                    rest_52
                                                                    pkh_43])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_42]])]))
                                                                    [(builtin equalsData)
                                                                    sig_48
                                                                    pkh_43]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_42]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_42]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_56]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_55]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_54]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_72]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                               (delay (error))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafefff1000100)]])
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