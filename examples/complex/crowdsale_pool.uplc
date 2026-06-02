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
                                                   [(lam cc_unwrapped_665
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_665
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
                                                                    [(lam eq_result_105
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_105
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
                                                                    [(lam eq_result_172
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_172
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
                                                                    [(lam pair_210
                                                                    [(lam txfields_204
                                                                    [(lam tl_205
                                                                    [(lam tl_206
                                                                    [(lam ash_outs_d_174
                                                                    [(lam ash_outs_l_175
                                                                    [(lam ash_out_176
                                                                    [(lam pair_199
                                                                    [(lam ash_out_fields_177
                                                                    [(lam ash_addr_178
                                                                    [(lam ash_addr_pair_179
                                                                    [(lam ash_addr_fields_180
                                                                    [(lam ash_pc_181
                                                                    [(lam ash_pc_pair_182
                                                                    [(lam ash_pc_tag_183
                                                                    [(lam ash_is_script_186
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_186
                                                                    (delay
                                                                    [(lam ash_pc_fields_184
                                                                    [(lam ash_hash_185
                                                                    [(lam ash_hash_eq_187
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_187
                                                                    (delay
                                                                    [(lam adatum_f_228
                                                                    [(lam adatum_f_229
                                                                    [(lam adatum_nil_221
                                                                    [(lam adatum_l_230
                                                                    [(lam adatum_l_231
                                                                    [(lam adatum_l_232
                                                                    [(lam adatum_exp_224
                                                                    [(lam pair_252
                                                                    [(lam txfields_246
                                                                    [(lam tl_247
                                                                    [(lam tl_248
                                                                    [(lam outputs_d_213
                                                                    [(lam outputs_l_214
                                                                    [(lam txout_215
                                                                    [(lam pair_241
                                                                    [(lam outfields_216
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam outdatum_217
                                                                    [(lam dpair_218
                                                                    [(lam dfields_219
                                                                    [(lam adatum_220
                                                                    [(lam eq_225
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_225
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_365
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
                                                                    [(lam y_420_int_423
                                                                    [(lam eq_result_424
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_424
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    y_420_int_423]])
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
                                                                    [(lam voa_outer_p_386
                                                                    [(lam lookup_fn_406
                                                                    [lookup_fn_406
                                                                    voa_outer_p_386])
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
                                                                    [(builtin bData)
                                                                    (con bytestring #544b7878)]]])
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
                                                                    [(builtin bData)
                                                                    (con bytestring #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_407]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_407]]))]])
                                                                    [(lam pair_383
                                                                    [(lam txfields_373
                                                                    [(lam tl_374
                                                                    [(lam tl_375
                                                                    [(lam tl_376
                                                                    [(lam tl_377
                                                                    [(lam vom_mint_d_370
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_370])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_377]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_376]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_375]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_374]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_373]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_383]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_274
                                                                    [(lam sov_name_b_275
                                                                    [(lam pair_358
                                                                    [(lam txfields_352
                                                                    [(lam tl_353
                                                                    [(lam tl_354
                                                                    [(lam sov_outs_d_266
                                                                    [(lam sov_outs_l_267
                                                                    [(lam sov_walker_268
                                                                    [sov_walker_268
                                                                    sov_outs_l_267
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
                                                                    (lam sov_self_269
                                                                    (lam sov_lst_270
                                                                    (lam sov_acc_271
                                                                    [(lam sov_empty_290
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_290
                                                                    (delay
                                                                    sov_acc_271)
                                                                    (delay
                                                                    [(lam sov_head_276
                                                                    [(lam pair_347
                                                                    [(lam sov_toflds_277
                                                                    [(lam sov_addr_278
                                                                    [(lam pair_343
                                                                    [(lam sov_aflds_279
                                                                    [(lam sov_cred_280
                                                                    [(lam sov_cpair_281
                                                                    [(lam sov_ctag_282
                                                                    [(lam sov_isscr_291
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_291
                                                                    (delay
                                                                    [(lam sov_cflds_283
                                                                    [(lam sov_ahash_284
                                                                    [(lam sov_hashe_292
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_292
                                                                    (delay
                                                                    [(lam tl_333
                                                                    [(lam sov_val_285
                                                                    [(lam sov_outer_286
                                                                    [(lam sov_amt_287
                                                                    [(lam sov_acc1_288
                                                                    [(lam sov_tail_289
                                                                    [sov_self_269
                                                                    sov_tail_289
                                                                    sov_acc1_288])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_270]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_271
                                                                    sov_amt_287]])
                                                                    [(lam lookup_fn_319
                                                                    [lookup_fn_319
                                                                    sov_outer_286])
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
                                                                    (lam lookup_lst_320
                                                                    [(lam lookup_empty_321
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_321
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_322
                                                                    [(lam lookup_key_323
                                                                    [(lam lookup_match_324
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_324
                                                                    (delay
                                                                    [(lam voa_inner_m_300
                                                                    [(lam voa_inner_p_301
                                                                    [(lam lookup_fn_305
                                                                    [lookup_fn_305
                                                                    voa_inner_p_301])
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
                                                                    (lam lookup_lst_306
                                                                    [(lam lookup_empty_307
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_307
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_308
                                                                    [(lam lookup_key_309
                                                                    [(lam lookup_match_310
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_310
                                                                    (delay
                                                                    [(lam voa_amount_d_302
                                                                    [(builtin unIData)
                                                                    voa_amount_d_302])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_308]])
                                                                    (delay
                                                                    [(lam lookup_tail_311
                                                                    [lookup_self
                                                                    lookup_tail_311])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_306]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_309
                                                                    sov_name_b_275]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_308]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_306]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_306]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_300]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_322]])
                                                                    (delay
                                                                    [(lam lookup_tail_325
                                                                    [lookup_self
                                                                    lookup_tail_325])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_320]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_323
                                                                    sov_policy_b_274]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_322]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_320]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_320]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_285]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_333]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_277]])
                                                                    (delay
                                                                    [(lam sov_tail_289
                                                                    [sov_self_269
                                                                    sov_tail_289
                                                                    sov_acc_271])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_270]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_284
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_283]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_281]])
                                                                    (delay
                                                                    [(lam sov_tail_289
                                                                    [sov_self_269
                                                                    sov_tail_289
                                                                    sov_acc_271])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_270]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_282
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_281]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_280]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_279]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_343]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_278]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_277]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_347]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_276]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_270]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_270]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_266]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_354]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_353]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_352]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_358]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_220
                                                                    adatum_exp_224]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_219]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_218]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_217]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_216]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_241]])
                                                                    [(builtin unConstrData)
                                                                    txout_215]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_214]])
                                                                    [(builtin unListData)
                                                                    outputs_d_213]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_248]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_247]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_246]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_252]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_232]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_DATUM]]]
                                                                    adatum_l_231]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_228
                                                                    adatum_l_230]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_229
                                                                    adatum_nil_221]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RAISED]])
                                                                    [(builtin iData)
                                                                    WS_PROJECTED_SOLD]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_185
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_184]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_182]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_183
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_182]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_181]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_180]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_179]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_178]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_177]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_199]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_176]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_175]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_174]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_206]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_205]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_204]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_210]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])]))
                                                                    [(lam pair_165
                                                                    [(lam txfields_159
                                                                    [(lam tl_160
                                                                    [(lam tl_161
                                                                    [(lam cto_outs_d_114
                                                                    [(lam cto_outs_l_115
                                                                    [(lam cto_walker_116
                                                                    [cto_walker_116
                                                                    cto_outs_l_115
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
                                                                    (lam cto_self_117
                                                                    (lam cto_lst_118
                                                                    (lam cto_acc_119
                                                                    [(lam cto_empty_133
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_133
                                                                    (delay
                                                                    cto_acc_119)
                                                                    (delay
                                                                    [(lam cto_head_122
                                                                    [(lam pair_154
                                                                    [(lam cto_toflds_123
                                                                    [(lam cto_addr_124
                                                                    [(lam pair_150
                                                                    [(lam cto_aflds_125
                                                                    [(lam cto_cred_126
                                                                    [(lam cto_cpair_127
                                                                    [(lam cto_ctag_128
                                                                    [(lam cto_isscr_134
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_134
                                                                    (delay
                                                                    [(lam cto_cflds_129
                                                                    [(lam cto_hash_130
                                                                    [(lam cto_hashe_135
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_135
                                                                    (delay
                                                                    [(lam cto_acc1_131
                                                                    [(lam cto_tail_132
                                                                    [cto_self_117
                                                                    cto_tail_132
                                                                    cto_acc1_131])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_118]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_119
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_132
                                                                    [cto_self_117
                                                                    cto_tail_132
                                                                    cto_acc_119])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_118]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_130
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_129]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_127]])
                                                                    (delay
                                                                    [(lam cto_tail_132
                                                                    [cto_self_117
                                                                    cto_tail_132
                                                                    cto_acc_119])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_118]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_128
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_127]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_126]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_125]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_150]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_124]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_123]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_154]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_122]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_118]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_118]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_114]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_161]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_160]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_159]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_165]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]]])
                                                                    [(lam x_107_int_110
                                                                    [(lam y_108_int_111
                                                                    [(builtin addInteger)
                                                                    x_107_int_110
                                                                    y_108_int_111])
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
                                                                    [(lam x_96_int_99
                                                                    [(builtin multiplyInteger)
                                                                    x_96_int_99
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
                                                                    SALE_REDEEMER]]]]]]])]))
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
                                                         [(lam cc_unwrapped_660
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_660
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
                                                           [(lam ignore_656
                                                              [(lam WS_NOW_FROM
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_491
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_491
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
                                                                    [(lam y_592_int_595
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID
                                                                    y_592_int_595])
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
                                                                    [(lam eq_result_655
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_655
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
                                                                    [(lam pair_648
                                                                    [(lam txfields_642
                                                                    [(lam tl_643
                                                                    [(lam tl_644
                                                                    [(lam cto_outs_d_597
                                                                    [(lam cto_outs_l_598
                                                                    [(lam cto_walker_599
                                                                    [cto_walker_599
                                                                    cto_outs_l_598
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
                                                                    (lam cto_self_600
                                                                    (lam cto_lst_601
                                                                    (lam cto_acc_602
                                                                    [(lam cto_empty_616
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_616
                                                                    (delay
                                                                    cto_acc_602)
                                                                    (delay
                                                                    [(lam cto_head_605
                                                                    [(lam pair_637
                                                                    [(lam cto_toflds_606
                                                                    [(lam cto_addr_607
                                                                    [(lam pair_633
                                                                    [(lam cto_aflds_608
                                                                    [(lam cto_cred_609
                                                                    [(lam cto_cpair_610
                                                                    [(lam cto_ctag_611
                                                                    [(lam cto_isscr_617
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_617
                                                                    (delay
                                                                    [(lam cto_cflds_612
                                                                    [(lam cto_hash_613
                                                                    [(lam cto_hashe_618
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_618
                                                                    (delay
                                                                    [(lam cto_acc1_614
                                                                    [(lam cto_tail_615
                                                                    [cto_self_600
                                                                    cto_tail_615
                                                                    cto_acc1_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_601]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_602
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_615
                                                                    [cto_self_600
                                                                    cto_tail_615
                                                                    cto_acc_602])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_601]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_613
                                                                    SALE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_612]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_610]])
                                                                    (delay
                                                                    [(lam cto_tail_615
                                                                    [cto_self_600
                                                                    cto_tail_615
                                                                    cto_acc_602])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_601]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_611
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_610]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_609]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_608]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_633]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_607]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_606]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_637]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_605]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_601]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_601]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_597]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_644]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_643]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_642]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_648]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]]])]))
                                                                    [(lam vpp_policy_b_504
                                                                    [(lam vpp_name_b_505
                                                                    [(lam pair_588
                                                                    [(lam txfields_582
                                                                    [(lam tl_583
                                                                    [(lam tl_584
                                                                    [(lam vpp_outs_d_496
                                                                    [(lam vpp_outs_l_497
                                                                    [(lam vpp_walker_498
                                                                    [vpp_walker_498
                                                                    vpp_outs_l_497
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
                                                                    (lam vpp_self_499
                                                                    (lam vpp_lst_500
                                                                    (lam vpp_acc_501
                                                                    [(lam vpp_empty_520
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_520
                                                                    (delay
                                                                    vpp_acc_501)
                                                                    (delay
                                                                    [(lam vpp_head_506
                                                                    [(lam pair_577
                                                                    [(lam vpp_oflds_507
                                                                    [(lam vpp_addr_508
                                                                    [(lam pair_573
                                                                    [(lam vpp_aflds_509
                                                                    [(lam vpp_cred_510
                                                                    [(lam vpp_cpair_511
                                                                    [(lam vpp_ctag_512
                                                                    [(lam vpp_ispk_521
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_521
                                                                    (delay
                                                                    [(lam vpp_cflds_513
                                                                    [(lam vpp_apkh_514
                                                                    [(lam vpp_match_522
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_522
                                                                    (delay
                                                                    [(lam tl_563
                                                                    [(lam vpp_val_515
                                                                    [(lam vpp_outer_516
                                                                    [(lam vpp_amt_517
                                                                    [(lam vpp_acc1_518
                                                                    [(lam vpp_tail_519
                                                                    [vpp_self_499
                                                                    vpp_tail_519
                                                                    vpp_acc1_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_500]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_501
                                                                    vpp_amt_517]])
                                                                    [(lam lookup_fn_549
                                                                    [lookup_fn_549
                                                                    vpp_outer_516])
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
                                                                    (lam lookup_lst_550
                                                                    [(lam lookup_empty_551
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_551
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_552
                                                                    [(lam lookup_key_553
                                                                    [(lam lookup_match_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_554
                                                                    (delay
                                                                    [(lam voa_inner_m_530
                                                                    [(lam voa_inner_p_531
                                                                    [(lam lookup_fn_535
                                                                    [lookup_fn_535
                                                                    voa_inner_p_531])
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
                                                                    (lam lookup_lst_536
                                                                    [(lam lookup_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_537
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_538
                                                                    [(lam lookup_key_539
                                                                    [(lam lookup_match_540
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_540
                                                                    (delay
                                                                    [(lam voa_amount_d_532
                                                                    [(builtin unIData)
                                                                    voa_amount_d_532])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_538]])
                                                                    (delay
                                                                    [(lam lookup_tail_541
                                                                    [lookup_self
                                                                    lookup_tail_541])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_536]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_539
                                                                    vpp_name_b_505]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_538]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_536]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_536]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_552]])
                                                                    (delay
                                                                    [(lam lookup_tail_555
                                                                    [lookup_self
                                                                    lookup_tail_555])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_550]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_553
                                                                    vpp_policy_b_504]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_552]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_550]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_550]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_515]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_563]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_507]])
                                                                    (delay
                                                                    [(lam vpp_tail_519
                                                                    [vpp_self_499
                                                                    vpp_tail_519
                                                                    vpp_acc_501])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_500]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_514
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SALE_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_513]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_511]])
                                                                    (delay
                                                                    [(lam vpp_tail_519
                                                                    [vpp_self_499
                                                                    vpp_tail_519
                                                                    vpp_acc_501])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_500]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_512
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_511]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_510]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_509]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_573]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_508]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_507]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_577]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_506]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_500]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_500]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_496]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_584]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_583]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_582]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_588]])
                                                                    [(builtin unConstrData)
                                                                    SALE_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                [(lam vf_ctx_pair
                                                                   [(lam vf_ctx_fields
                                                                    [(lam tl_470
                                                                    [(lam tl_471
                                                                    [(lam tl_472
                                                                    [(lam tl_473
                                                                    [(lam tl_474
                                                                    [(lam tl_475
                                                                    [(lam tl_476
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
                                                                    tl_472]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_471]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_470]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                  [(builtin unConstrData)
                                                                    SALE_CONTEXT]]])
                                                             [(lam pair_456
                                                                [(lam txfields_438
                                                                   [(lam tl_439
                                                                    [(lam tl_440
                                                                    [(lam tl_441
                                                                    [(lam tl_442
                                                                    [(lam tl_443
                                                                    [(lam tl_444
                                                                    [(lam tl_445
                                                                    [(lam tl_446
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_428
                                                                    [check_sig_428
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
                                                                    (lam sigs_426
                                                                    (lam pkh_427
                                                                    [(lam empty_430
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_430
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_432
                                                                    [(lam match_434
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_434
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_436
                                                                    [self
                                                                    rest_436
                                                                    pkh_427])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_426]])]))
                                                                    [(builtin equalsData)
                                                                    sig_432
                                                                    pkh_427]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_426]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_426]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    tl_441]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_440]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_439]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_438]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_456]])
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