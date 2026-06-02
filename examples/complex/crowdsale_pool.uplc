(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SALE_CONTEXT
           [(lam v3_ctx_tail1
              [(lam SALE_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam SALE_DATUM
                                            [(lam SALE_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_668
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_668
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             SALE_REDEEMER]]]]]
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam x_1_int_5
                                                            [(lam gt_result_6
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   gt_result_6
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(builtin lessThanInteger)
                                                                (con integer 0)
                                                                x_1_int_5]])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (builtin tailList))
                                                                 [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                   [(builtin unConstrData)
                                                                    SALE_REDEEMER]]]]]]
                                                         (delay (error))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_8_int_12
                                                                  [(lam gt_result_13
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_13
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_8_int_12]])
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
                                                                    SALE_REDEEMER]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 [(lam WS_NOW_FROM
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_NOW_FROM
                                                                    (con integer 1000)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NOW_TO
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 2000)
                                                                    WS_NOW_TO]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PROJECTED_SOLD
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 10000)
                                                                    WS_PROJECTED_SOLD]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PRICE_LHS
                                                                    [(lam WS_PRICE_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_108
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_108
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_PRICE_LHS
                                                                    WS_PRICE_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_RAISED
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_175
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_175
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
                                                                    [(lam pair_213
                                                                    [(lam txfields_207
                                                                    [(lam tl_208
                                                                    [(lam tl_209
                                                                    [(lam ash_outs_d_177
                                                                    [(lam ash_outs_l_178
                                                                    [(lam ash_out_179
                                                                    [(lam pair_202
                                                                    [(lam ash_out_fields_180
                                                                    [(lam ash_addr_181
                                                                    [(lam ash_addr_pair_182
                                                                    [(lam ash_addr_fields_183
                                                                    [(lam ash_pc_184
                                                                    [(lam ash_pc_pair_185
                                                                    [(lam ash_pc_tag_186
                                                                    [(lam ash_is_script_189
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_189
                                                                    (delay
                                                                    [(lam ash_pc_fields_187
                                                                    [(lam ash_hash_188
                                                                    [(lam ash_hash_eq_190
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_190
                                                                    (delay
                                                                    [(lam adatum_f_231
                                                                    [(lam adatum_f_232
                                                                    [(lam adatum_nil_224
                                                                    [(lam adatum_l_233
                                                                    [(lam adatum_l_234
                                                                    [(lam adatum_l_235
                                                                    [(lam adatum_exp_227
                                                                    [(lam pair_255
                                                                    [(lam txfields_249
                                                                    [(lam tl_250
                                                                    [(lam tl_251
                                                                    [(lam outputs_d_216
                                                                    [(lam outputs_l_217
                                                                    [(lam txout_218
                                                                    [(lam pair_244
                                                                    [(lam outfields_219
                                                                    [(lam tl_239
                                                                    [(lam tl_240
                                                                    [(lam outdatum_220
                                                                    [(lam dpair_221
                                                                    [(lam dfields_222
                                                                    [(lam adatum_223
                                                                    [(lam eq_228
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_228
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_368
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_368
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_LOVELACE
                                                                    WS_NEW_RAISED]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_423_int_426
                                                                    [(lam eq_result_427
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_427
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    y_423_int_426]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_389
                                                                    [(lam lookup_fn_409
                                                                    [lookup_fn_409
                                                                    voa_outer_p_389])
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
                                                                    (lam lookup_lst_410
                                                                    [(lam lookup_empty_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_411
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_412
                                                                    [(lam lookup_key_413
                                                                    [(lam lookup_match_414
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_414
                                                                    (delay
                                                                    [(lam voa_inner_m_390
                                                                    [(lam voa_inner_p_391
                                                                    [(lam lookup_fn_395
                                                                    [lookup_fn_395
                                                                    voa_inner_p_391])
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
                                                                    (lam lookup_lst_396
                                                                    [(lam lookup_empty_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_397
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_398
                                                                    [(lam lookup_key_399
                                                                    [(lam lookup_match_400
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_400
                                                                    (delay
                                                                    [(lam voa_amount_d_392
                                                                    [(builtin unIData)
                                                                    voa_amount_d_392])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_398]])
                                                                    (delay
                                                                    [(lam lookup_tail_401
                                                                    [lookup_self
                                                                    lookup_tail_401])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_396]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_399
                                                                    [(builtin bData)
                                                                    (con bytestring #544b7878)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_398]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_396]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_396]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_412]])
                                                                    (delay
                                                                    [(lam lookup_tail_415
                                                                    [lookup_self
                                                                    lookup_tail_415])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_410]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_413
                                                                    [(builtin bData)
                                                                    (con bytestring #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_410]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_410]]))]])
                                                                    [(lam pair_386
                                                                    [(lam txfields_376
                                                                    [(lam tl_377
                                                                    [(lam tl_378
                                                                    [(lam tl_379
                                                                    [(lam tl_380
                                                                    [(lam vom_mint_d_373
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_373])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_380]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_379]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_378]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_377]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_376]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_386]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_277
                                                                    [(lam sov_name_b_278
                                                                    [(lam pair_361
                                                                    [(lam txfields_355
                                                                    [(lam tl_356
                                                                    [(lam tl_357
                                                                    [(lam sov_outs_d_269
                                                                    [(lam sov_outs_l_270
                                                                    [(lam sov_walker_271
                                                                    [sov_walker_271
                                                                    sov_outs_l_270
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
                                                                    (lam sov_self_272
                                                                    (lam sov_lst_273
                                                                    (lam sov_acc_274
                                                                    [(lam sov_empty_293
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_293
                                                                    (delay
                                                                    sov_acc_274)
                                                                    (delay
                                                                    [(lam sov_head_279
                                                                    [(lam pair_350
                                                                    [(lam sov_toflds_280
                                                                    [(lam sov_addr_281
                                                                    [(lam pair_346
                                                                    [(lam sov_aflds_282
                                                                    [(lam sov_cred_283
                                                                    [(lam sov_cpair_284
                                                                    [(lam sov_ctag_285
                                                                    [(lam sov_isscr_294
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_294
                                                                    (delay
                                                                    [(lam sov_cflds_286
                                                                    [(lam sov_ahash_287
                                                                    [(lam sov_hashe_295
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_295
                                                                    (delay
                                                                    [(lam tl_336
                                                                    [(lam sov_val_288
                                                                    [(lam sov_outer_289
                                                                    [(lam sov_amt_290
                                                                    [(lam sov_acc1_291
                                                                    [(lam sov_tail_292
                                                                    [sov_self_272
                                                                    sov_tail_292
                                                                    sov_acc1_291])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_273]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_274
                                                                    sov_amt_290]])
                                                                    [(lam lookup_fn_322
                                                                    [lookup_fn_322
                                                                    sov_outer_289])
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
                                                                    (lam lookup_lst_323
                                                                    [(lam lookup_empty_324
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_324
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_325
                                                                    [(lam lookup_key_326
                                                                    [(lam lookup_match_327
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_327
                                                                    (delay
                                                                    [(lam voa_inner_m_303
                                                                    [(lam voa_inner_p_304
                                                                    [(lam lookup_fn_308
                                                                    [lookup_fn_308
                                                                    voa_inner_p_304])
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
                                                                    (lam lookup_lst_309
                                                                    [(lam lookup_empty_310
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_310
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_311
                                                                    [(lam lookup_key_312
                                                                    [(lam lookup_match_313
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_313
                                                                    (delay
                                                                    [(lam voa_amount_d_305
                                                                    [(builtin unIData)
                                                                    voa_amount_d_305])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_311]])
                                                                    (delay
                                                                    [(lam lookup_tail_314
                                                                    [lookup_self
                                                                    lookup_tail_314])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_309]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_312
                                                                    sov_name_b_278]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_311]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_309]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_309]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_303]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_325]])
                                                                    (delay
                                                                    [(lam lookup_tail_328
                                                                    [lookup_self
                                                                    lookup_tail_328])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_323]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_326
                                                                    sov_policy_b_277]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_325]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_323]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_323]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_288]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_336]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_280]])
                                                                    (delay
                                                                    [(lam sov_tail_292
                                                                    [sov_self_272
                                                                    sov_tail_292
                                                                    sov_acc_274])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_273]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_287
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_286]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_284]])
                                                                    (delay
                                                                    [(lam sov_tail_292
                                                                    [sov_self_272
                                                                    sov_tail_292
                                                                    sov_acc_274])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_273]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_285
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_284]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_283]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_282]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_346]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_281]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_280]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_350]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_279]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_273]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_273]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_269]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_357]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_356]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_355]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_361]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_223
                                                                    adatum_exp_227]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_222]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_221]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_220]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_240]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_239]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_219]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_244]])
                                                                    [(builtin unConstrData)
                                                                    txout_218]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_217]])
                                                                    [(builtin unListData)
                                                                    outputs_d_216]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_251]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_250]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_249]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_255]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_235]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_DATUM]]]
                                                                    adatum_l_234]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_231
                                                                    adatum_l_233]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_232
                                                                    adatum_nil_224]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RAISED]])
                                                                    [(builtin iData)
                                                                    WS_PROJECTED_SOLD]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_188
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_187]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_185]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_186
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_185]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_184]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_183]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_182]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_181]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_180]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_202]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_179]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_178]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_177]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_209]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_208]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_207]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_213]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])]))
                                                                    [(lam pair_168
                                                                    [(lam txfields_162
                                                                    [(lam tl_163
                                                                    [(lam tl_164
                                                                    [(lam cto_outs_d_117
                                                                    [(lam cto_outs_l_118
                                                                    [(lam cto_walker_119
                                                                    [cto_walker_119
                                                                    cto_outs_l_118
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
                                                                    (lam cto_self_120
                                                                    (lam cto_lst_121
                                                                    (lam cto_acc_122
                                                                    [(lam cto_empty_136
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_136
                                                                    (delay
                                                                    cto_acc_122)
                                                                    (delay
                                                                    [(lam cto_head_125
                                                                    [(lam pair_157
                                                                    [(lam cto_toflds_126
                                                                    [(lam cto_addr_127
                                                                    [(lam pair_153
                                                                    [(lam cto_aflds_128
                                                                    [(lam cto_cred_129
                                                                    [(lam cto_cpair_130
                                                                    [(lam cto_ctag_131
                                                                    [(lam cto_isscr_137
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_137
                                                                    (delay
                                                                    [(lam cto_cflds_132
                                                                    [(lam cto_hash_133
                                                                    [(lam cto_hashe_138
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_138
                                                                    (delay
                                                                    [(lam cto_acc1_134
                                                                    [(lam cto_tail_135
                                                                    [cto_self_120
                                                                    cto_tail_135
                                                                    cto_acc1_134])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_121]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_122
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_135
                                                                    [cto_self_120
                                                                    cto_tail_135
                                                                    cto_acc_122])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_121]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_133
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_132]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_130]])
                                                                    (delay
                                                                    [(lam cto_tail_135
                                                                    [cto_self_120
                                                                    cto_tail_135
                                                                    cto_acc_122])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_121]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_131
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_130]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_129]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_128]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_153]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_127]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_126]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_157]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_125]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_121]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_121]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_117]])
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
                                                                    SALE_CONTEXT]]])
                                                                    [(lam x_110_int_113
                                                                    [(lam y_111_int_114
                                                                    [(builtin addInteger)
                                                                    x_110_int_113
                                                                    y_111_int_114])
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
                                                                    SALE_REDEEMER]]]]]]])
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
                                                                    SALE_DATUM]]]]]]]])]))
                                                                    [(lam x_99_int_102
                                                                    [(builtin multiplyInteger)
                                                                    x_99_int_102
                                                                    (con integer 100)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_REDEEMER]]]]]]])
                                                                    [(lam y_94_int_96
                                                                    [(builtin addInteger)
                                                                    (con integer 0)
                                                                    y_94_int_96])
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
                                                                    SALE_REDEEMER]]]]]]]])]))
                                                                    [(lam x_81_int_84
                                                                    [(lam y_82_int_85
                                                                    [(builtin addInteger)
                                                                    x_81_int_84
                                                                    y_82_int_85])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_REDEEMER]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_DATUM]]]]]]])]))
                                                                    [(lam vt_ctx_pair
                                                                    [(lam vt_ctx_fields
                                                                    [(lam tl_59
                                                                    [(lam tl_60
                                                                    [(lam tl_61
                                                                    [(lam tl_62
                                                                    [(lam tl_63
                                                                    [(lam tl_64
                                                                    [(lam tl_65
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
                                                                    tl_59]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vt_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vt_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]]])]))
                                                                   [(lam vf_ctx_pair
                                                                    [(lam vf_ctx_fields
                                                                    [(lam tl_26
                                                                    [(lam tl_27
                                                                    [(lam tl_28
                                                                    [(lam tl_29
                                                                    [(lam tl_30
                                                                    [(lam tl_31
                                                                    [(lam tl_32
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
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]]])]))]))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_663
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_663
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   SALE_REDEEMER]]]]]
                                                         (delay
                                                           [(lam ignore_659
                                                              [(lam WS_NOW_FROM
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_494
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_494
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 2000)
                                                                    WS_NOW_FROM]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_595_int_598
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID
                                                                    y_595_int_598])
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
                                                                    SALE_DATUM]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_658
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_658
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_COUNT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_651
                                                                    [(lam txfields_645
                                                                    [(lam tl_646
                                                                    [(lam tl_647
                                                                    [(lam cto_outs_d_600
                                                                    [(lam cto_outs_l_601
                                                                    [(lam cto_walker_602
                                                                    [cto_walker_602
                                                                    cto_outs_l_601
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
                                                                    (lam cto_self_603
                                                                    (lam cto_lst_604
                                                                    (lam cto_acc_605
                                                                    [(lam cto_empty_619
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_619
                                                                    (delay
                                                                    cto_acc_605)
                                                                    (delay
                                                                    [(lam cto_head_608
                                                                    [(lam pair_640
                                                                    [(lam cto_toflds_609
                                                                    [(lam cto_addr_610
                                                                    [(lam pair_636
                                                                    [(lam cto_aflds_611
                                                                    [(lam cto_cred_612
                                                                    [(lam cto_cpair_613
                                                                    [(lam cto_ctag_614
                                                                    [(lam cto_isscr_620
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_620
                                                                    (delay
                                                                    [(lam cto_cflds_615
                                                                    [(lam cto_hash_616
                                                                    [(lam cto_hashe_621
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_621
                                                                    (delay
                                                                    [(lam cto_acc1_617
                                                                    [(lam cto_tail_618
                                                                    [cto_self_603
                                                                    cto_tail_618
                                                                    cto_acc1_617])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_604]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_605
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_618
                                                                    [cto_self_603
                                                                    cto_tail_618
                                                                    cto_acc_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_604]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_616
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_615]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_613]])
                                                                    (delay
                                                                    [(lam cto_tail_618
                                                                    [cto_self_603
                                                                    cto_tail_618
                                                                    cto_acc_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_604]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_614
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_613]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_612]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_611]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_636]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_610]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_609]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_640]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_608]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_604]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_604]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_600]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_647]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_646]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_645]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_651]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]]])]))
                                                                    [(lam vpp_policy_b_507
                                                                    [(lam vpp_name_b_508
                                                                    [(lam pair_591
                                                                    [(lam txfields_585
                                                                    [(lam tl_586
                                                                    [(lam tl_587
                                                                    [(lam vpp_outs_d_499
                                                                    [(lam vpp_outs_l_500
                                                                    [(lam vpp_walker_501
                                                                    [vpp_walker_501
                                                                    vpp_outs_l_500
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
                                                                    (lam vpp_self_502
                                                                    (lam vpp_lst_503
                                                                    (lam vpp_acc_504
                                                                    [(lam vpp_empty_523
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_523
                                                                    (delay
                                                                    vpp_acc_504)
                                                                    (delay
                                                                    [(lam vpp_head_509
                                                                    [(lam pair_580
                                                                    [(lam vpp_oflds_510
                                                                    [(lam vpp_addr_511
                                                                    [(lam pair_576
                                                                    [(lam vpp_aflds_512
                                                                    [(lam vpp_cred_513
                                                                    [(lam vpp_cpair_514
                                                                    [(lam vpp_ctag_515
                                                                    [(lam vpp_ispk_524
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_524
                                                                    (delay
                                                                    [(lam vpp_cflds_516
                                                                    [(lam vpp_apkh_517
                                                                    [(lam vpp_match_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_525
                                                                    (delay
                                                                    [(lam tl_566
                                                                    [(lam vpp_val_518
                                                                    [(lam vpp_outer_519
                                                                    [(lam vpp_amt_520
                                                                    [(lam vpp_acc1_521
                                                                    [(lam vpp_tail_522
                                                                    [vpp_self_502
                                                                    vpp_tail_522
                                                                    vpp_acc1_521])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_503]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_504
                                                                    vpp_amt_520]])
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    vpp_outer_519])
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
                                                                    (lam lookup_lst_553
                                                                    [(lam lookup_empty_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_554
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_555
                                                                    [(lam lookup_key_556
                                                                    [(lam lookup_match_557
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_557
                                                                    (delay
                                                                    [(lam voa_inner_m_533
                                                                    [(lam voa_inner_p_534
                                                                    [(lam lookup_fn_538
                                                                    [lookup_fn_538
                                                                    voa_inner_p_534])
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
                                                                    (lam lookup_lst_539
                                                                    [(lam lookup_empty_540
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_540
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_541
                                                                    [(lam lookup_key_542
                                                                    [(lam lookup_match_543
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_543
                                                                    (delay
                                                                    [(lam voa_amount_d_535
                                                                    [(builtin unIData)
                                                                    voa_amount_d_535])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_541]])
                                                                    (delay
                                                                    [(lam lookup_tail_544
                                                                    [lookup_self
                                                                    lookup_tail_544])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_539]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_542
                                                                    vpp_name_b_508]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_541]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_539]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_539]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_533]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_555]])
                                                                    (delay
                                                                    [(lam lookup_tail_558
                                                                    [lookup_self
                                                                    lookup_tail_558])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_553]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_556
                                                                    vpp_policy_b_507]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_518]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_566]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_510]])
                                                                    (delay
                                                                    [(lam vpp_tail_522
                                                                    [vpp_self_502
                                                                    vpp_tail_522
                                                                    vpp_acc_504])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_503]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_517
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_516]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_514]])
                                                                    (delay
                                                                    [(lam vpp_tail_522
                                                                    [vpp_self_502
                                                                    vpp_tail_522
                                                                    vpp_acc_504])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_503]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_515
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_514]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_512]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_576]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_511]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_510]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_580]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_509]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_503]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_503]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_499]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_587]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_586]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_585]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_591]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                [(lam vf_ctx_pair
                                                                   [(lam vf_ctx_fields
                                                                    [(lam tl_473
                                                                    [(lam tl_474
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam tl_479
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
                                                                    tl_479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_474]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_473]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                  [(builtin unConstrData)
                                                                    SALE_CONTEXT]]])
                                                             [(lam pair_459
                                                                [(lam txfields_441
                                                                   [(lam tl_442
                                                                    [(lam tl_443
                                                                    [(lam tl_444
                                                                    [(lam tl_445
                                                                    [(lam tl_446
                                                                    [(lam tl_447
                                                                    [(lam tl_448
                                                                    [(lam tl_449
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_431
                                                                    [check_sig_431
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_DATUM]]]])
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
                                                                    (lam sigs_429
                                                                    (lam pkh_430
                                                                    [(lam empty_433
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_433
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_435
                                                                    [(lam match_437
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_437
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_439
                                                                    [self
                                                                    rest_439
                                                                    pkh_430])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_429]])]))
                                                                    [(builtin equalsData)
                                                                    sig_435
                                                                    pkh_430]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_429]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_429]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_449]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_448]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_447]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_446]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_445]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_444]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_443]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_442]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_441]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_459]])
                                                               [(builtin unConstrData)
                                                                 SALE_CONTEXT]]])
                                                         (delay (error))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe5011550100)]])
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