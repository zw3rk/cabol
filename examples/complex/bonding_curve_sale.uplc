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
                                                   [(lam x_155_int_159
                                                      [(lam gt_result_160
                                                         (force
                                                           [(force
                                                              (builtin ifThenElse))
                                                             gt_result_160
                                                             (delay
                                                               (con bool False))
                                                             (delay
                                                               (con bool True))]))
                                                        [(builtin lessThanInteger)
                                                          (con integer 0)
                                                          x_155_int_159]])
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
                                                         [(lam x_162_int_166
                                                            [(lam gt_result_167
                                                               (force
                                                                 [(force
                                                                    (builtin ifThenElse))
                                                                   gt_result_167
                                                                   (delay
                                                                    (con bool False))
                                                                   (delay
                                                                    (con bool True))]))
                                                              [(builtin lessThanInteger)
                                                                (con integer 0)
                                                                x_162_int_166]])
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
                                                         (delay (error))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam x_169_int_173
                                                                  [(builtin lessThanInteger)
                                                                    x_169_int_173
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_175_int_179
                                                                    [(builtin lessThanInteger)
                                                                    x_175_int_179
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_189
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_189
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
                                                                    [(lam WS_LHS
                                                                    [(lam WS_DOUBLE_SUPPLY
                                                                    [(lam WS_IDX_RANGE
                                                                    [(lam WS_LINEAR_PART
                                                                    [(lam WS_INNER
                                                                    [(lam WS_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_49
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_49
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LHS
                                                                    WS_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_SUPPLY
                                                                    [(lam WS_NEW_LOVELACE
                                                                    [(lam WS_EXPECTED_MINT_uw_66
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_249
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_249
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
                                                                    [(lam pair_287
                                                                    [(lam txfields_281
                                                                    [(lam tl_282
                                                                    [(lam tl_283
                                                                    [(lam ash_outs_d_251
                                                                    [(lam ash_outs_l_252
                                                                    [(lam ash_out_253
                                                                    [(lam pair_276
                                                                    [(lam ash_out_fields_254
                                                                    [(lam ash_addr_255
                                                                    [(lam ash_addr_pair_256
                                                                    [(lam ash_addr_fields_257
                                                                    [(lam ash_pc_258
                                                                    [(lam ash_pc_pair_259
                                                                    [(lam ash_pc_tag_260
                                                                    [(lam ash_is_script_263
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_263
                                                                    (delay
                                                                    [(lam ash_pc_fields_261
                                                                    [(lam ash_hash_262
                                                                    [(lam ash_hash_eq_264
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_264
                                                                    (delay
                                                                    [(lam adatum_f_309
                                                                    [(lam adatum_f_310
                                                                    [(lam adatum_nil_298
                                                                    [(lam adatum_l_311
                                                                    [(lam adatum_l_312
                                                                    [(lam adatum_l_313
                                                                    [(lam adatum_l_314
                                                                    [(lam adatum_l_315
                                                                    [(lam adatum_l_316
                                                                    [(lam adatum_l_317
                                                                    [(lam adatum_exp_301
                                                                    [(lam pair_337
                                                                    [(lam txfields_331
                                                                    [(lam tl_332
                                                                    [(lam tl_333
                                                                    [(lam outputs_d_290
                                                                    [(lam outputs_l_291
                                                                    [(lam txout_292
                                                                    [(lam pair_326
                                                                    [(lam outfields_293
                                                                    [(lam tl_321
                                                                    [(lam tl_322
                                                                    [(lam outdatum_294
                                                                    [(lam dpair_295
                                                                    [(lam dfields_296
                                                                    [(lam adatum_297
                                                                    [(lam eq_302
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_302
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_454
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_454
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_LOVELACE
                                                                    WS_NEW_LOVELACE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_508
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_508
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_EXPECTED_MINT_uw_66]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_471
                                                                    [(lam lookup_fn_491
                                                                    [lookup_fn_491
                                                                    voa_outer_p_471])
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
                                                                    (lam lookup_lst_492
                                                                    [(lam lookup_empty_493
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_493
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_494
                                                                    [(lam lookup_key_495
                                                                    [(lam lookup_match_496
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_496
                                                                    (delay
                                                                    [(lam voa_inner_m_472
                                                                    [(lam voa_inner_p_473
                                                                    [(lam lookup_fn_477
                                                                    [lookup_fn_477
                                                                    voa_inner_p_473])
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
                                                                    (lam lookup_lst_478
                                                                    [(lam lookup_empty_479
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_479
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_480
                                                                    [(lam lookup_key_481
                                                                    [(lam lookup_match_482
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_482
                                                                    (delay
                                                                    [(lam voa_amount_d_474
                                                                    [(builtin unIData)
                                                                    voa_amount_d_474])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_480]])
                                                                    (delay
                                                                    [(lam lookup_tail_483
                                                                    [lookup_self
                                                                    lookup_tail_483])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_478]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_481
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_480]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_478]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_478]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_472]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_494]])
                                                                    (delay
                                                                    [(lam lookup_tail_497
                                                                    [lookup_self
                                                                    lookup_tail_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_492]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_495
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_494]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_492]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_492]]))]])
                                                                    [(lam pair_468
                                                                    [(lam txfields_458
                                                                    [(lam tl_459
                                                                    [(lam tl_460
                                                                    [(lam tl_461
                                                                    [(lam tl_462
                                                                    [(lam vom_mint_d_455
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_455])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_462]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_461]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_460]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_459]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_458]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_468]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_363
                                                                    [(lam sov_name_b_364
                                                                    [(lam pair_447
                                                                    [(lam txfields_441
                                                                    [(lam tl_442
                                                                    [(lam tl_443
                                                                    [(lam sov_outs_d_355
                                                                    [(lam sov_outs_l_356
                                                                    [(lam sov_walker_357
                                                                    [sov_walker_357
                                                                    sov_outs_l_356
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
                                                                    (lam sov_self_358
                                                                    (lam sov_lst_359
                                                                    (lam sov_acc_360
                                                                    [(lam sov_empty_379
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_379
                                                                    (delay
                                                                    sov_acc_360)
                                                                    (delay
                                                                    [(lam sov_head_365
                                                                    [(lam pair_436
                                                                    [(lam sov_toflds_366
                                                                    [(lam sov_addr_367
                                                                    [(lam pair_432
                                                                    [(lam sov_aflds_368
                                                                    [(lam sov_cred_369
                                                                    [(lam sov_cpair_370
                                                                    [(lam sov_ctag_371
                                                                    [(lam sov_isscr_380
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_380
                                                                    (delay
                                                                    [(lam sov_cflds_372
                                                                    [(lam sov_ahash_373
                                                                    [(lam sov_hashe_381
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_381
                                                                    (delay
                                                                    [(lam tl_422
                                                                    [(lam sov_val_374
                                                                    [(lam sov_outer_375
                                                                    [(lam sov_amt_376
                                                                    [(lam sov_acc1_377
                                                                    [(lam sov_tail_378
                                                                    [sov_self_358
                                                                    sov_tail_378
                                                                    sov_acc1_377])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_359]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_360
                                                                    sov_amt_376]])
                                                                    [(lam lookup_fn_408
                                                                    [lookup_fn_408
                                                                    sov_outer_375])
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
                                                                    (lam lookup_lst_409
                                                                    [(lam lookup_empty_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_410
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_411
                                                                    [(lam lookup_key_412
                                                                    [(lam lookup_match_413
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_413
                                                                    (delay
                                                                    [(lam voa_inner_m_389
                                                                    [(lam voa_inner_p_390
                                                                    [(lam lookup_fn_394
                                                                    [lookup_fn_394
                                                                    voa_inner_p_390])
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
                                                                    (lam lookup_lst_395
                                                                    [(lam lookup_empty_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_396
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_397
                                                                    [(lam lookup_key_398
                                                                    [(lam lookup_match_399
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_399
                                                                    (delay
                                                                    [(lam voa_amount_d_391
                                                                    [(builtin unIData)
                                                                    voa_amount_d_391])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_397]])
                                                                    (delay
                                                                    [(lam lookup_tail_400
                                                                    [lookup_self
                                                                    lookup_tail_400])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_395]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_398
                                                                    sov_name_b_364]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_397]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_395]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_395]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_411]])
                                                                    (delay
                                                                    [(lam lookup_tail_414
                                                                    [lookup_self
                                                                    lookup_tail_414])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_409]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_412
                                                                    sov_policy_b_363]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_411]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_409]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_409]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_422]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_366]])
                                                                    (delay
                                                                    [(lam sov_tail_378
                                                                    [sov_self_358
                                                                    sov_tail_378
                                                                    sov_acc_360])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_359]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_373
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_372]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_370]])
                                                                    (delay
                                                                    [(lam sov_tail_378
                                                                    [sov_self_358
                                                                    sov_tail_378
                                                                    sov_acc_360])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_359]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_371
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_370]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_369]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_368]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_432]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_367]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_366]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_436]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_365]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_359]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_359]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_355]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    pair_447]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_297
                                                                    adatum_exp_301]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_296]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_295]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_294]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_322]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_321]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_293]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_326]])
                                                                    [(builtin unConstrData)
                                                                    txout_292]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_291]])
                                                                    [(builtin unListData)
                                                                    outputs_d_290]])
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
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_317]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_316]])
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
                                                                    adatum_l_315]])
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
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_314]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]
                                                                    adatum_l_313]])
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
                                                                    POOL_DATUM]]]]]]]
                                                                    adatum_l_312]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_309
                                                                    adatum_l_311]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_310
                                                                    adatum_nil_298]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_LOVELACE]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_262
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_261]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_259]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_260
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_259]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_258]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_257]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_256]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_254]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_276]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_253]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_252]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_251]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_283]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_282]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_281]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_287]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_242
                                                                    [(lam txfields_236
                                                                    [(lam tl_237
                                                                    [(lam tl_238
                                                                    [(lam cto_outs_d_191
                                                                    [(lam cto_outs_l_192
                                                                    [(lam cto_walker_193
                                                                    [cto_walker_193
                                                                    cto_outs_l_192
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
                                                                    (lam cto_self_194
                                                                    (lam cto_lst_195
                                                                    (lam cto_acc_196
                                                                    [(lam cto_empty_210
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_210
                                                                    (delay
                                                                    cto_acc_196)
                                                                    (delay
                                                                    [(lam cto_head_199
                                                                    [(lam pair_231
                                                                    [(lam cto_toflds_200
                                                                    [(lam cto_addr_201
                                                                    [(lam pair_227
                                                                    [(lam cto_aflds_202
                                                                    [(lam cto_cred_203
                                                                    [(lam cto_cpair_204
                                                                    [(lam cto_ctag_205
                                                                    [(lam cto_isscr_211
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_211
                                                                    (delay
                                                                    [(lam cto_cflds_206
                                                                    [(lam cto_hash_207
                                                                    [(lam cto_hashe_212
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_212
                                                                    (delay
                                                                    [(lam cto_acc1_208
                                                                    [(lam cto_tail_209
                                                                    [cto_self_194
                                                                    cto_tail_209
                                                                    cto_acc1_208])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_195]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_196
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_209
                                                                    [cto_self_194
                                                                    cto_tail_209
                                                                    cto_acc_196])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_195]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_207
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_206]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_204]])
                                                                    (delay
                                                                    [(lam cto_tail_209
                                                                    [cto_self_194
                                                                    cto_tail_209
                                                                    cto_acc_196])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_195]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_205
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_204]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_203]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_202]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_227]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_201]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_200]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_231]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_199]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_195]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_195]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_238]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_236]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_242]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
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
                                                                    [(lam x_59_int_62
                                                                    [(lam y_60_int_63
                                                                    [(builtin addInteger)
                                                                    x_59_int_62
                                                                    y_60_int_63])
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
                                                                    POOL_DATUM]]]]]]]]]]]])
                                                                    [(lam x_51_int_54
                                                                    [(lam y_52_int_55
                                                                    [(builtin addInteger)
                                                                    x_51_int_54
                                                                    y_52_int_55])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]])]))
                                                                    [(lam x_40_int_43
                                                                    [(builtin multiplyInteger)
                                                                    x_40_int_43
                                                                    WS_INNER])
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
                                                                    [(lam y_31
                                                                    [(builtin addInteger)
                                                                    WS_LINEAR_PART
                                                                    y_31])
                                                                    [(lam y_35_int_37
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 2)
                                                                    y_35_int_37])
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
                                                                    POOL_DATUM]]]]]]]]]]])
                                                                    [(lam x_24_int_27
                                                                    [(builtin multiplyInteger)
                                                                    x_24_int_27
                                                                    WS_IDX_RANGE])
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
                                                                    POOL_DATUM]]]]]]]]])
                                                                    [(lam x_14
                                                                    [(builtin subtractInteger)
                                                                    x_14
                                                                    (con integer 1)])
                                                                    [(lam y_19_int_21
                                                                    [(builtin addInteger)
                                                                    WS_DOUBLE_SUPPLY
                                                                    y_19_int_21])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]]])
                                                                    [(lam y_9_int_11
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 2)
                                                                    y_9_int_11])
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
                                                                    POOL_DATUM]]]]]]]]]]])
                                                                    [(lam y_3_int_5
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 2)
                                                                    y_3_int_5])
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
                                                                    POOL_REDEEMER]]]]]]]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_184
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_184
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_68_int_72
                                                                    [(lam y_69_int_73
                                                                    [(builtin lessThanInteger)
                                                                    y_69_int_73
                                                                    x_68_int_72])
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
                                                                    POOL_DATUM]]]]]]]]]])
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_76_int_80
                                                                    [(lam y_77_int_81
                                                                    [(builtin lessThanInteger)
                                                                    y_77_int_81
                                                                    x_76_int_80])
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
                                                                    POOL_DATUM]]]]]]]]]]])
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
                                                                    [(lam WS_LHS
                                                                    [(lam WS_DOUBLE_SUPPLY
                                                                    [(lam WS_IDX_RANGE
                                                                    [(lam WS_LINEAR_PART
                                                                    [(lam WS_INNER
                                                                    [(lam WS_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_132
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_132
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LHS
                                                                    WS_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_SUPPLY
                                                                    [(lam WS_NEW_LOVELACE
                                                                    [(lam WS_EXPECTED_MINT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_249
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_249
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
                                                                    [(lam pair_287
                                                                    [(lam txfields_281
                                                                    [(lam tl_282
                                                                    [(lam tl_283
                                                                    [(lam ash_outs_d_251
                                                                    [(lam ash_outs_l_252
                                                                    [(lam ash_out_253
                                                                    [(lam pair_276
                                                                    [(lam ash_out_fields_254
                                                                    [(lam ash_addr_255
                                                                    [(lam ash_addr_pair_256
                                                                    [(lam ash_addr_fields_257
                                                                    [(lam ash_pc_258
                                                                    [(lam ash_pc_pair_259
                                                                    [(lam ash_pc_tag_260
                                                                    [(lam ash_is_script_263
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_263
                                                                    (delay
                                                                    [(lam ash_pc_fields_261
                                                                    [(lam ash_hash_262
                                                                    [(lam ash_hash_eq_264
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_264
                                                                    (delay
                                                                    [(lam adatum_f_309
                                                                    [(lam adatum_f_310
                                                                    [(lam adatum_nil_298
                                                                    [(lam adatum_l_311
                                                                    [(lam adatum_l_312
                                                                    [(lam adatum_l_313
                                                                    [(lam adatum_l_314
                                                                    [(lam adatum_l_315
                                                                    [(lam adatum_l_316
                                                                    [(lam adatum_l_317
                                                                    [(lam adatum_exp_301
                                                                    [(lam pair_337
                                                                    [(lam txfields_331
                                                                    [(lam tl_332
                                                                    [(lam tl_333
                                                                    [(lam outputs_d_290
                                                                    [(lam outputs_l_291
                                                                    [(lam txout_292
                                                                    [(lam pair_326
                                                                    [(lam outfields_293
                                                                    [(lam tl_321
                                                                    [(lam tl_322
                                                                    [(lam outdatum_294
                                                                    [(lam dpair_295
                                                                    [(lam dfields_296
                                                                    [(lam adatum_297
                                                                    [(lam eq_302
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_302
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_454
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_454
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_LOVELACE
                                                                    WS_NEW_LOVELACE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_508
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_508
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_EXPECTED_MINT]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_471
                                                                    [(lam lookup_fn_491
                                                                    [lookup_fn_491
                                                                    voa_outer_p_471])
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
                                                                    (lam lookup_lst_492
                                                                    [(lam lookup_empty_493
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_493
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_494
                                                                    [(lam lookup_key_495
                                                                    [(lam lookup_match_496
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_496
                                                                    (delay
                                                                    [(lam voa_inner_m_472
                                                                    [(lam voa_inner_p_473
                                                                    [(lam lookup_fn_477
                                                                    [lookup_fn_477
                                                                    voa_inner_p_473])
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
                                                                    (lam lookup_lst_478
                                                                    [(lam lookup_empty_479
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_479
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_480
                                                                    [(lam lookup_key_481
                                                                    [(lam lookup_match_482
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_482
                                                                    (delay
                                                                    [(lam voa_amount_d_474
                                                                    [(builtin unIData)
                                                                    voa_amount_d_474])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_480]])
                                                                    (delay
                                                                    [(lam lookup_tail_483
                                                                    [lookup_self
                                                                    lookup_tail_483])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_478]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_481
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_480]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_478]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_478]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_472]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_494]])
                                                                    (delay
                                                                    [(lam lookup_tail_497
                                                                    [lookup_self
                                                                    lookup_tail_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_492]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_495
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_494]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_492]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_492]]))]])
                                                                    [(lam pair_468
                                                                    [(lam txfields_458
                                                                    [(lam tl_459
                                                                    [(lam tl_460
                                                                    [(lam tl_461
                                                                    [(lam tl_462
                                                                    [(lam vom_mint_d_455
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_455])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_462]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_461]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_460]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_459]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_458]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_468]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_363
                                                                    [(lam sov_name_b_364
                                                                    [(lam pair_447
                                                                    [(lam txfields_441
                                                                    [(lam tl_442
                                                                    [(lam tl_443
                                                                    [(lam sov_outs_d_355
                                                                    [(lam sov_outs_l_356
                                                                    [(lam sov_walker_357
                                                                    [sov_walker_357
                                                                    sov_outs_l_356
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
                                                                    (lam sov_self_358
                                                                    (lam sov_lst_359
                                                                    (lam sov_acc_360
                                                                    [(lam sov_empty_379
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_379
                                                                    (delay
                                                                    sov_acc_360)
                                                                    (delay
                                                                    [(lam sov_head_365
                                                                    [(lam pair_436
                                                                    [(lam sov_toflds_366
                                                                    [(lam sov_addr_367
                                                                    [(lam pair_432
                                                                    [(lam sov_aflds_368
                                                                    [(lam sov_cred_369
                                                                    [(lam sov_cpair_370
                                                                    [(lam sov_ctag_371
                                                                    [(lam sov_isscr_380
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_380
                                                                    (delay
                                                                    [(lam sov_cflds_372
                                                                    [(lam sov_ahash_373
                                                                    [(lam sov_hashe_381
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_381
                                                                    (delay
                                                                    [(lam tl_422
                                                                    [(lam sov_val_374
                                                                    [(lam sov_outer_375
                                                                    [(lam sov_amt_376
                                                                    [(lam sov_acc1_377
                                                                    [(lam sov_tail_378
                                                                    [sov_self_358
                                                                    sov_tail_378
                                                                    sov_acc1_377])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_359]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_360
                                                                    sov_amt_376]])
                                                                    [(lam lookup_fn_408
                                                                    [lookup_fn_408
                                                                    sov_outer_375])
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
                                                                    (lam lookup_lst_409
                                                                    [(lam lookup_empty_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_410
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_411
                                                                    [(lam lookup_key_412
                                                                    [(lam lookup_match_413
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_413
                                                                    (delay
                                                                    [(lam voa_inner_m_389
                                                                    [(lam voa_inner_p_390
                                                                    [(lam lookup_fn_394
                                                                    [lookup_fn_394
                                                                    voa_inner_p_390])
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
                                                                    (lam lookup_lst_395
                                                                    [(lam lookup_empty_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_396
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_397
                                                                    [(lam lookup_key_398
                                                                    [(lam lookup_match_399
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_399
                                                                    (delay
                                                                    [(lam voa_amount_d_391
                                                                    [(builtin unIData)
                                                                    voa_amount_d_391])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_397]])
                                                                    (delay
                                                                    [(lam lookup_tail_400
                                                                    [lookup_self
                                                                    lookup_tail_400])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_395]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_398
                                                                    sov_name_b_364]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_397]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_395]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_395]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_411]])
                                                                    (delay
                                                                    [(lam lookup_tail_414
                                                                    [lookup_self
                                                                    lookup_tail_414])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_409]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_412
                                                                    sov_policy_b_363]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_411]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_409]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_409]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_422]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_366]])
                                                                    (delay
                                                                    [(lam sov_tail_378
                                                                    [sov_self_358
                                                                    sov_tail_378
                                                                    sov_acc_360])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_359]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_373
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_372]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_370]])
                                                                    (delay
                                                                    [(lam sov_tail_378
                                                                    [sov_self_358
                                                                    sov_tail_378
                                                                    sov_acc_360])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_359]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_371
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_370]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_369]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_368]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_432]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_367]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_366]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_436]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_365]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_359]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_359]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_355]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    pair_447]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_297
                                                                    adatum_exp_301]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_296]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_295]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_294]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_322]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_321]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_293]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_326]])
                                                                    [(builtin unConstrData)
                                                                    txout_292]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_291]])
                                                                    [(builtin unListData)
                                                                    outputs_d_290]])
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
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_317]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_316]])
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
                                                                    adatum_l_315]])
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
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_314]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]
                                                                    adatum_l_313]])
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
                                                                    POOL_DATUM]]]]]]]
                                                                    adatum_l_312]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_309
                                                                    adatum_l_311]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_310
                                                                    adatum_nil_298]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_LOVELACE]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_262
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_261]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_259]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_260
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_259]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_258]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_257]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_256]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_255]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_254]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_276]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_253]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_252]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_251]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_283]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_282]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_281]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_287]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_242
                                                                    [(lam txfields_236
                                                                    [(lam tl_237
                                                                    [(lam tl_238
                                                                    [(lam cto_outs_d_191
                                                                    [(lam cto_outs_l_192
                                                                    [(lam cto_walker_193
                                                                    [cto_walker_193
                                                                    cto_outs_l_192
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
                                                                    (lam cto_self_194
                                                                    (lam cto_lst_195
                                                                    (lam cto_acc_196
                                                                    [(lam cto_empty_210
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_210
                                                                    (delay
                                                                    cto_acc_196)
                                                                    (delay
                                                                    [(lam cto_head_199
                                                                    [(lam pair_231
                                                                    [(lam cto_toflds_200
                                                                    [(lam cto_addr_201
                                                                    [(lam pair_227
                                                                    [(lam cto_aflds_202
                                                                    [(lam cto_cred_203
                                                                    [(lam cto_cpair_204
                                                                    [(lam cto_ctag_205
                                                                    [(lam cto_isscr_211
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_211
                                                                    (delay
                                                                    [(lam cto_cflds_206
                                                                    [(lam cto_hash_207
                                                                    [(lam cto_hashe_212
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_212
                                                                    (delay
                                                                    [(lam cto_acc1_208
                                                                    [(lam cto_tail_209
                                                                    [cto_self_194
                                                                    cto_tail_209
                                                                    cto_acc1_208])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_195]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_196
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_209
                                                                    [cto_self_194
                                                                    cto_tail_209
                                                                    cto_acc_196])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_195]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_207
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_206]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_204]])
                                                                    (delay
                                                                    [(lam cto_tail_209
                                                                    [cto_self_194
                                                                    cto_tail_209
                                                                    cto_acc_196])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_195]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_205
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_204]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_203]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_202]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_227]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_201]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_200]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_231]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_199]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_195]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_195]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_238]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_236]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_242]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam y_151_int_153
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_151_int_153])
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
                                                                    [(lam x_142_int_145
                                                                    [(lam y_143_int_146
                                                                    [(builtin subtractInteger)
                                                                    x_142_int_145
                                                                    y_143_int_146])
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
                                                                    POOL_DATUM]]]]]]]]]]]])
                                                                    [(lam x_134_int_137
                                                                    [(lam y_135_int_138
                                                                    [(builtin subtractInteger)
                                                                    x_134_int_137
                                                                    y_135_int_138])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]])]))
                                                                    [(lam x_123_int_126
                                                                    [(builtin multiplyInteger)
                                                                    x_123_int_126
                                                                    WS_INNER])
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
                                                                    [(lam y_114
                                                                    [(builtin addInteger)
                                                                    WS_LINEAR_PART
                                                                    y_114])
                                                                    [(lam y_118_int_120
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 2)
                                                                    y_118_int_120])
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
                                                                    POOL_DATUM]]]]]]]]]]])
                                                                    [(lam x_107_int_110
                                                                    [(builtin multiplyInteger)
                                                                    x_107_int_110
                                                                    WS_IDX_RANGE])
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
                                                                    POOL_DATUM]]]]]]]]])
                                                                    [(lam x_97
                                                                    [(builtin subtractInteger)
                                                                    x_97
                                                                    (con integer 1)])
                                                                    [(lam y_102_int_104
                                                                    [(builtin subtractInteger)
                                                                    WS_DOUBLE_SUPPLY
                                                                    y_102_int_104])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]]])
                                                                    [(lam y_92_int_94
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 2)
                                                                    y_92_int_94])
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
                                                                    POOL_DATUM]]]]]]]]]]])
                                                                    [(lam y_86_int_88
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 2)
                                                                    y_86_int_88])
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
                                                                    (error))]))]))]))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafedddddddd)]])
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