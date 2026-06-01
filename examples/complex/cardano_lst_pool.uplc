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
                                                   [(lam cc_unwrapped_179
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_179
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
                                                                    POOL_REDEEMER]]]]]]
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
                                                                    POOL_REDEEMER]]]]]]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_15_int_19
                                                                    [(builtin equalsInteger)
                                                                    x_15_int_19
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_21_int_25
                                                                    [(lam y_22_int_26
                                                                    [(lam eq_result_27
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_27
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_21_int_25
                                                                    y_22_int_26]])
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
                                                                    POOL_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SUPPLY
                                                                    [(lam WS_EXPECTED_MINT_uw_67
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_239
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_239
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
                                                                    [(lam pair_277
                                                                    [(lam txfields_271
                                                                    [(lam tl_272
                                                                    [(lam tl_273
                                                                    [(lam ash_outs_d_241
                                                                    [(lam ash_outs_l_242
                                                                    [(lam ash_out_243
                                                                    [(lam pair_266
                                                                    [(lam ash_out_fields_244
                                                                    [(lam ash_addr_245
                                                                    [(lam ash_addr_pair_246
                                                                    [(lam ash_addr_fields_247
                                                                    [(lam ash_pc_248
                                                                    [(lam ash_pc_pair_249
                                                                    [(lam ash_pc_tag_250
                                                                    [(lam ash_is_script_253
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_253
                                                                    (delay
                                                                    [(lam ash_pc_fields_251
                                                                    [(lam ash_hash_252
                                                                    [(lam ash_hash_eq_254
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_254
                                                                    (delay
                                                                    [(lam adatum_f_297
                                                                    [(lam adatum_f_298
                                                                    [(lam adatum_nil_288
                                                                    [(lam adatum_l_299
                                                                    [(lam adatum_l_300
                                                                    [(lam adatum_l_301
                                                                    [(lam adatum_l_302
                                                                    [(lam adatum_l_303
                                                                    [(lam adatum_exp_291
                                                                    [(lam pair_323
                                                                    [(lam txfields_317
                                                                    [(lam tl_318
                                                                    [(lam tl_319
                                                                    [(lam outputs_d_280
                                                                    [(lam outputs_l_281
                                                                    [(lam txout_282
                                                                    [(lam pair_312
                                                                    [(lam outfields_283
                                                                    [(lam tl_307
                                                                    [(lam tl_308
                                                                    [(lam outdatum_284
                                                                    [(lam dpair_285
                                                                    [(lam dfields_286
                                                                    [(lam adatum_287
                                                                    [(lam eq_292
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_292
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_438
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_438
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
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_492
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_492
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_EXPECTED_MINT_uw_67]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_455
                                                                    [(lam lookup_fn_475
                                                                    [lookup_fn_475
                                                                    voa_outer_p_455])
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
                                                                    (lam lookup_lst_476
                                                                    [(lam lookup_empty_477
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_477
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_478
                                                                    [(lam lookup_key_479
                                                                    [(lam lookup_match_480
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_480
                                                                    (delay
                                                                    [(lam voa_inner_m_456
                                                                    [(lam voa_inner_p_457
                                                                    [(lam lookup_fn_461
                                                                    [lookup_fn_461
                                                                    voa_inner_p_457])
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
                                                                    (lam lookup_lst_462
                                                                    [(lam lookup_empty_463
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_463
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_464
                                                                    [(lam lookup_key_465
                                                                    [(lam lookup_match_466
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_466
                                                                    (delay
                                                                    [(lam voa_amount_d_458
                                                                    [(builtin unIData)
                                                                    voa_amount_d_458])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_464]])
                                                                    (delay
                                                                    [(lam lookup_tail_467
                                                                    [lookup_self
                                                                    lookup_tail_467])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_462]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_465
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
                                                                    lookup_head_p_464]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_462]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_462]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_456]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_478]])
                                                                    (delay
                                                                    [(lam lookup_tail_481
                                                                    [lookup_self
                                                                    lookup_tail_481])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_476]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_479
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
                                                                    lookup_head_p_478]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_476]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_476]]))]])
                                                                    [(lam pair_452
                                                                    [(lam txfields_442
                                                                    [(lam tl_443
                                                                    [(lam tl_444
                                                                    [(lam tl_445
                                                                    [(lam tl_446
                                                                    [(lam vom_mint_d_439
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_439])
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
                                                                    txfields_442]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_452]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_347
                                                                    [(lam sov_name_b_348
                                                                    [(lam pair_431
                                                                    [(lam txfields_425
                                                                    [(lam tl_426
                                                                    [(lam tl_427
                                                                    [(lam sov_outs_d_339
                                                                    [(lam sov_outs_l_340
                                                                    [(lam sov_walker_341
                                                                    [sov_walker_341
                                                                    sov_outs_l_340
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
                                                                    (lam sov_self_342
                                                                    (lam sov_lst_343
                                                                    (lam sov_acc_344
                                                                    [(lam sov_empty_363
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_363
                                                                    (delay
                                                                    sov_acc_344)
                                                                    (delay
                                                                    [(lam sov_head_349
                                                                    [(lam pair_420
                                                                    [(lam sov_toflds_350
                                                                    [(lam sov_addr_351
                                                                    [(lam pair_416
                                                                    [(lam sov_aflds_352
                                                                    [(lam sov_cred_353
                                                                    [(lam sov_cpair_354
                                                                    [(lam sov_ctag_355
                                                                    [(lam sov_isscr_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_364
                                                                    (delay
                                                                    [(lam sov_cflds_356
                                                                    [(lam sov_ahash_357
                                                                    [(lam sov_hashe_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_365
                                                                    (delay
                                                                    [(lam tl_406
                                                                    [(lam sov_val_358
                                                                    [(lam sov_outer_359
                                                                    [(lam sov_amt_360
                                                                    [(lam sov_acc1_361
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc1_361])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_344
                                                                    sov_amt_360]])
                                                                    [(lam lookup_fn_392
                                                                    [lookup_fn_392
                                                                    sov_outer_359])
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
                                                                    [(lam voa_inner_m_373
                                                                    [(lam voa_inner_p_374
                                                                    [(lam lookup_fn_378
                                                                    [lookup_fn_378
                                                                    voa_inner_p_374])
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
                                                                    (lam lookup_lst_379
                                                                    [(lam lookup_empty_380
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_380
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_381
                                                                    [(lam lookup_key_382
                                                                    [(lam lookup_match_383
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_383
                                                                    (delay
                                                                    [(lam voa_amount_d_375
                                                                    [(builtin unIData)
                                                                    voa_amount_d_375])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_381]])
                                                                    (delay
                                                                    [(lam lookup_tail_384
                                                                    [lookup_self
                                                                    lookup_tail_384])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_379]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_382
                                                                    sov_name_b_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_381]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_379]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_379]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_373]])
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
                                                                    sov_policy_b_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_393]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_393]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_358]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_406]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_350]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_357
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_354]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_355
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_354]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_352]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_416]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_420]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_427]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_426]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_425]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_431]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_287
                                                                    adatum_exp_291]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_286]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_285]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_284]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_308]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_307]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_283]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_312]])
                                                                    [(builtin unConstrData)
                                                                    txout_282]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_281]])
                                                                    [(builtin unListData)
                                                                    outputs_d_280]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_319]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_318]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_317]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_323]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_303]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_302]])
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
                                                                    adatum_l_301]])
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
                                                                    adatum_l_300]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_297
                                                                    adatum_l_299]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_298
                                                                    adatum_nil_288]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_252
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_251]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_249]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_250
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_249]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_246]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_245]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_244]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_266]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_243]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_242]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_241]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_273]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_272]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_271]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_277]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_232
                                                                    [(lam txfields_226
                                                                    [(lam tl_227
                                                                    [(lam tl_228
                                                                    [(lam cto_outs_d_181
                                                                    [(lam cto_outs_l_182
                                                                    [(lam cto_walker_183
                                                                    [cto_walker_183
                                                                    cto_outs_l_182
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
                                                                    (lam cto_self_184
                                                                    (lam cto_lst_185
                                                                    (lam cto_acc_186
                                                                    [(lam cto_empty_200
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_200
                                                                    (delay
                                                                    cto_acc_186)
                                                                    (delay
                                                                    [(lam cto_head_189
                                                                    [(lam pair_221
                                                                    [(lam cto_toflds_190
                                                                    [(lam cto_addr_191
                                                                    [(lam pair_217
                                                                    [(lam cto_aflds_192
                                                                    [(lam cto_cred_193
                                                                    [(lam cto_cpair_194
                                                                    [(lam cto_ctag_195
                                                                    [(lam cto_isscr_201
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_201
                                                                    (delay
                                                                    [(lam cto_cflds_196
                                                                    [(lam cto_hash_197
                                                                    [(lam cto_hashe_202
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_202
                                                                    (delay
                                                                    [(lam cto_acc1_198
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc1_198])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_186
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_197
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_196]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_194]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_195
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_194]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_192]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_217]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_221]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_189]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_185]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_185]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_181]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_228]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_227]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_226]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_232]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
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
                                                                    [(lam x_60_int_63
                                                                    [(lam y_61_int_64
                                                                    [(builtin addInteger)
                                                                    x_60_int_63
                                                                    y_61_int_64])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]])
                                                                    [(lam x_52_int_55
                                                                    [(lam y_53_int_56
                                                                    [(builtin addInteger)
                                                                    x_52_int_55
                                                                    y_53_int_56])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]])]))
                                                                    (delay
                                                                    [(lam WS_NAV_LHS
                                                                    [(lam WS_NAV_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_50
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_50
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_NAV_LHS
                                                                    WS_NAV_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SUPPLY
                                                                    [(lam WS_EXPECTED_MINT_uw_67
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_239
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_239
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
                                                                    [(lam pair_277
                                                                    [(lam txfields_271
                                                                    [(lam tl_272
                                                                    [(lam tl_273
                                                                    [(lam ash_outs_d_241
                                                                    [(lam ash_outs_l_242
                                                                    [(lam ash_out_243
                                                                    [(lam pair_266
                                                                    [(lam ash_out_fields_244
                                                                    [(lam ash_addr_245
                                                                    [(lam ash_addr_pair_246
                                                                    [(lam ash_addr_fields_247
                                                                    [(lam ash_pc_248
                                                                    [(lam ash_pc_pair_249
                                                                    [(lam ash_pc_tag_250
                                                                    [(lam ash_is_script_253
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_253
                                                                    (delay
                                                                    [(lam ash_pc_fields_251
                                                                    [(lam ash_hash_252
                                                                    [(lam ash_hash_eq_254
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_254
                                                                    (delay
                                                                    [(lam adatum_f_297
                                                                    [(lam adatum_f_298
                                                                    [(lam adatum_nil_288
                                                                    [(lam adatum_l_299
                                                                    [(lam adatum_l_300
                                                                    [(lam adatum_l_301
                                                                    [(lam adatum_l_302
                                                                    [(lam adatum_l_303
                                                                    [(lam adatum_exp_291
                                                                    [(lam pair_323
                                                                    [(lam txfields_317
                                                                    [(lam tl_318
                                                                    [(lam tl_319
                                                                    [(lam outputs_d_280
                                                                    [(lam outputs_l_281
                                                                    [(lam txout_282
                                                                    [(lam pair_312
                                                                    [(lam outfields_283
                                                                    [(lam tl_307
                                                                    [(lam tl_308
                                                                    [(lam outdatum_284
                                                                    [(lam dpair_285
                                                                    [(lam dfields_286
                                                                    [(lam adatum_287
                                                                    [(lam eq_292
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_292
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_438
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_438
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
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_492
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_492
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_EXPECTED_MINT_uw_67]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_455
                                                                    [(lam lookup_fn_475
                                                                    [lookup_fn_475
                                                                    voa_outer_p_455])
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
                                                                    (lam lookup_lst_476
                                                                    [(lam lookup_empty_477
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_477
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_478
                                                                    [(lam lookup_key_479
                                                                    [(lam lookup_match_480
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_480
                                                                    (delay
                                                                    [(lam voa_inner_m_456
                                                                    [(lam voa_inner_p_457
                                                                    [(lam lookup_fn_461
                                                                    [lookup_fn_461
                                                                    voa_inner_p_457])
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
                                                                    (lam lookup_lst_462
                                                                    [(lam lookup_empty_463
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_463
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_464
                                                                    [(lam lookup_key_465
                                                                    [(lam lookup_match_466
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_466
                                                                    (delay
                                                                    [(lam voa_amount_d_458
                                                                    [(builtin unIData)
                                                                    voa_amount_d_458])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_464]])
                                                                    (delay
                                                                    [(lam lookup_tail_467
                                                                    [lookup_self
                                                                    lookup_tail_467])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_462]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_465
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
                                                                    lookup_head_p_464]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_462]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_462]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_456]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_478]])
                                                                    (delay
                                                                    [(lam lookup_tail_481
                                                                    [lookup_self
                                                                    lookup_tail_481])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_476]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_479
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
                                                                    lookup_head_p_478]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_476]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_476]]))]])
                                                                    [(lam pair_452
                                                                    [(lam txfields_442
                                                                    [(lam tl_443
                                                                    [(lam tl_444
                                                                    [(lam tl_445
                                                                    [(lam tl_446
                                                                    [(lam vom_mint_d_439
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_439])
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
                                                                    txfields_442]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_452]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_347
                                                                    [(lam sov_name_b_348
                                                                    [(lam pair_431
                                                                    [(lam txfields_425
                                                                    [(lam tl_426
                                                                    [(lam tl_427
                                                                    [(lam sov_outs_d_339
                                                                    [(lam sov_outs_l_340
                                                                    [(lam sov_walker_341
                                                                    [sov_walker_341
                                                                    sov_outs_l_340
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
                                                                    (lam sov_self_342
                                                                    (lam sov_lst_343
                                                                    (lam sov_acc_344
                                                                    [(lam sov_empty_363
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_363
                                                                    (delay
                                                                    sov_acc_344)
                                                                    (delay
                                                                    [(lam sov_head_349
                                                                    [(lam pair_420
                                                                    [(lam sov_toflds_350
                                                                    [(lam sov_addr_351
                                                                    [(lam pair_416
                                                                    [(lam sov_aflds_352
                                                                    [(lam sov_cred_353
                                                                    [(lam sov_cpair_354
                                                                    [(lam sov_ctag_355
                                                                    [(lam sov_isscr_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_364
                                                                    (delay
                                                                    [(lam sov_cflds_356
                                                                    [(lam sov_ahash_357
                                                                    [(lam sov_hashe_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_365
                                                                    (delay
                                                                    [(lam tl_406
                                                                    [(lam sov_val_358
                                                                    [(lam sov_outer_359
                                                                    [(lam sov_amt_360
                                                                    [(lam sov_acc1_361
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc1_361])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_344
                                                                    sov_amt_360]])
                                                                    [(lam lookup_fn_392
                                                                    [lookup_fn_392
                                                                    sov_outer_359])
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
                                                                    [(lam voa_inner_m_373
                                                                    [(lam voa_inner_p_374
                                                                    [(lam lookup_fn_378
                                                                    [lookup_fn_378
                                                                    voa_inner_p_374])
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
                                                                    (lam lookup_lst_379
                                                                    [(lam lookup_empty_380
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_380
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_381
                                                                    [(lam lookup_key_382
                                                                    [(lam lookup_match_383
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_383
                                                                    (delay
                                                                    [(lam voa_amount_d_375
                                                                    [(builtin unIData)
                                                                    voa_amount_d_375])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_381]])
                                                                    (delay
                                                                    [(lam lookup_tail_384
                                                                    [lookup_self
                                                                    lookup_tail_384])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_379]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_382
                                                                    sov_name_b_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_381]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_379]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_379]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_373]])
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
                                                                    sov_policy_b_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_393]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_393]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_358]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_406]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_350]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_357
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_354]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_355
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_354]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_352]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_416]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_420]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_427]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_426]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_425]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_431]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_287
                                                                    adatum_exp_291]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_286]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_285]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_284]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_308]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_307]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_283]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_312]])
                                                                    [(builtin unConstrData)
                                                                    txout_282]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_281]])
                                                                    [(builtin unListData)
                                                                    outputs_d_280]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_319]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_318]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_317]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_323]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_303]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_302]])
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
                                                                    adatum_l_301]])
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
                                                                    adatum_l_300]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_297
                                                                    adatum_l_299]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_298
                                                                    adatum_nil_288]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_252
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_251]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_249]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_250
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_249]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_246]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_245]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_244]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_266]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_243]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_242]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_241]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_273]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_272]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_271]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_277]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_232
                                                                    [(lam txfields_226
                                                                    [(lam tl_227
                                                                    [(lam tl_228
                                                                    [(lam cto_outs_d_181
                                                                    [(lam cto_outs_l_182
                                                                    [(lam cto_walker_183
                                                                    [cto_walker_183
                                                                    cto_outs_l_182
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
                                                                    (lam cto_self_184
                                                                    (lam cto_lst_185
                                                                    (lam cto_acc_186
                                                                    [(lam cto_empty_200
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_200
                                                                    (delay
                                                                    cto_acc_186)
                                                                    (delay
                                                                    [(lam cto_head_189
                                                                    [(lam pair_221
                                                                    [(lam cto_toflds_190
                                                                    [(lam cto_addr_191
                                                                    [(lam pair_217
                                                                    [(lam cto_aflds_192
                                                                    [(lam cto_cred_193
                                                                    [(lam cto_cpair_194
                                                                    [(lam cto_ctag_195
                                                                    [(lam cto_isscr_201
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_201
                                                                    (delay
                                                                    [(lam cto_cflds_196
                                                                    [(lam cto_hash_197
                                                                    [(lam cto_hashe_202
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_202
                                                                    (delay
                                                                    [(lam cto_acc1_198
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc1_198])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_186
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_197
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_196]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_194]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_195
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_194]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_192]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_217]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_221]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_189]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_185]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_185]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_181]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_228]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_227]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_226]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_232]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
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
                                                                    [(lam x_60_int_63
                                                                    [(lam y_61_int_64
                                                                    [(builtin addInteger)
                                                                    x_60_int_63
                                                                    y_61_int_64])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]])
                                                                    [(lam x_52_int_55
                                                                    [(lam y_53_int_56
                                                                    [(builtin addInteger)
                                                                    x_52_int_55
                                                                    y_53_int_56])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]])]))
                                                                    [(lam x_39_int_42
                                                                    [(lam y_40_int_43
                                                                    [(builtin multiplyInteger)
                                                                    x_39_int_42
                                                                    y_40_int_43])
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
                                                                    POOL_DATUM]]]]]]]]])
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
                                                                    [(lam x_31_int_34
                                                                    [(lam y_32_int_35
                                                                    [(builtin multiplyInteger)
                                                                    x_31_int_34
                                                                    y_32_int_35])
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
                                                                    POOL_DATUM]]]]]]]])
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
                                                                    POOL_REDEEMER]]]]]]]])]))]))]))
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_174
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_174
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
                                                               [(lam x_69_int_73
                                                                  [(lam gt_result_74
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_74
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_69_int_73]])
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
                                                                    [(lam x_76_int_80
                                                                    [(lam gt_result_81
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_81
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_76_int_80]])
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_83_int_87
                                                                    [(lam gt_result_88
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_88
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_83_int_87]])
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
                                                                    [(lam x_90_int_94
                                                                    [(lam y_91_int_95
                                                                    [(builtin lessThanInteger)
                                                                    y_91_int_95
                                                                    x_90_int_94])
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
                                                                    POOL_DATUM]]]]]]]]])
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_98_int_102
                                                                    [(lam y_99_int_103
                                                                    [(builtin lessThanInteger)
                                                                    y_99_int_103
                                                                    x_98_int_102])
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
                                                                    POOL_DATUM]]]]]]]])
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
                                                                    [(lam WS_NAV_LHS
                                                                    [(lam WS_NAV_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_126
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_126
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_NAV_LHS
                                                                    WS_NAV_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SUPPLY
                                                                    [(lam WS_EXPECTED_MINT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_239
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_239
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
                                                                    [(lam pair_277
                                                                    [(lam txfields_271
                                                                    [(lam tl_272
                                                                    [(lam tl_273
                                                                    [(lam ash_outs_d_241
                                                                    [(lam ash_outs_l_242
                                                                    [(lam ash_out_243
                                                                    [(lam pair_266
                                                                    [(lam ash_out_fields_244
                                                                    [(lam ash_addr_245
                                                                    [(lam ash_addr_pair_246
                                                                    [(lam ash_addr_fields_247
                                                                    [(lam ash_pc_248
                                                                    [(lam ash_pc_pair_249
                                                                    [(lam ash_pc_tag_250
                                                                    [(lam ash_is_script_253
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_253
                                                                    (delay
                                                                    [(lam ash_pc_fields_251
                                                                    [(lam ash_hash_252
                                                                    [(lam ash_hash_eq_254
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_254
                                                                    (delay
                                                                    [(lam adatum_f_297
                                                                    [(lam adatum_f_298
                                                                    [(lam adatum_nil_288
                                                                    [(lam adatum_l_299
                                                                    [(lam adatum_l_300
                                                                    [(lam adatum_l_301
                                                                    [(lam adatum_l_302
                                                                    [(lam adatum_l_303
                                                                    [(lam adatum_exp_291
                                                                    [(lam pair_323
                                                                    [(lam txfields_317
                                                                    [(lam tl_318
                                                                    [(lam tl_319
                                                                    [(lam outputs_d_280
                                                                    [(lam outputs_l_281
                                                                    [(lam txout_282
                                                                    [(lam pair_312
                                                                    [(lam outfields_283
                                                                    [(lam tl_307
                                                                    [(lam tl_308
                                                                    [(lam outdatum_284
                                                                    [(lam dpair_285
                                                                    [(lam dfields_286
                                                                    [(lam adatum_287
                                                                    [(lam eq_292
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_292
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_438
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_438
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
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_492
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_492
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
                                                                    [(lam voa_outer_p_455
                                                                    [(lam lookup_fn_475
                                                                    [lookup_fn_475
                                                                    voa_outer_p_455])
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
                                                                    (lam lookup_lst_476
                                                                    [(lam lookup_empty_477
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_477
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_478
                                                                    [(lam lookup_key_479
                                                                    [(lam lookup_match_480
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_480
                                                                    (delay
                                                                    [(lam voa_inner_m_456
                                                                    [(lam voa_inner_p_457
                                                                    [(lam lookup_fn_461
                                                                    [lookup_fn_461
                                                                    voa_inner_p_457])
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
                                                                    (lam lookup_lst_462
                                                                    [(lam lookup_empty_463
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_463
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_464
                                                                    [(lam lookup_key_465
                                                                    [(lam lookup_match_466
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_466
                                                                    (delay
                                                                    [(lam voa_amount_d_458
                                                                    [(builtin unIData)
                                                                    voa_amount_d_458])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_464]])
                                                                    (delay
                                                                    [(lam lookup_tail_467
                                                                    [lookup_self
                                                                    lookup_tail_467])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_462]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_465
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
                                                                    lookup_head_p_464]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_462]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_462]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_456]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_478]])
                                                                    (delay
                                                                    [(lam lookup_tail_481
                                                                    [lookup_self
                                                                    lookup_tail_481])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_476]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_479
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
                                                                    lookup_head_p_478]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_476]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_476]]))]])
                                                                    [(lam pair_452
                                                                    [(lam txfields_442
                                                                    [(lam tl_443
                                                                    [(lam tl_444
                                                                    [(lam tl_445
                                                                    [(lam tl_446
                                                                    [(lam vom_mint_d_439
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_439])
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
                                                                    txfields_442]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_452]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_347
                                                                    [(lam sov_name_b_348
                                                                    [(lam pair_431
                                                                    [(lam txfields_425
                                                                    [(lam tl_426
                                                                    [(lam tl_427
                                                                    [(lam sov_outs_d_339
                                                                    [(lam sov_outs_l_340
                                                                    [(lam sov_walker_341
                                                                    [sov_walker_341
                                                                    sov_outs_l_340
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
                                                                    (lam sov_self_342
                                                                    (lam sov_lst_343
                                                                    (lam sov_acc_344
                                                                    [(lam sov_empty_363
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_363
                                                                    (delay
                                                                    sov_acc_344)
                                                                    (delay
                                                                    [(lam sov_head_349
                                                                    [(lam pair_420
                                                                    [(lam sov_toflds_350
                                                                    [(lam sov_addr_351
                                                                    [(lam pair_416
                                                                    [(lam sov_aflds_352
                                                                    [(lam sov_cred_353
                                                                    [(lam sov_cpair_354
                                                                    [(lam sov_ctag_355
                                                                    [(lam sov_isscr_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_364
                                                                    (delay
                                                                    [(lam sov_cflds_356
                                                                    [(lam sov_ahash_357
                                                                    [(lam sov_hashe_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_365
                                                                    (delay
                                                                    [(lam tl_406
                                                                    [(lam sov_val_358
                                                                    [(lam sov_outer_359
                                                                    [(lam sov_amt_360
                                                                    [(lam sov_acc1_361
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc1_361])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_344
                                                                    sov_amt_360]])
                                                                    [(lam lookup_fn_392
                                                                    [lookup_fn_392
                                                                    sov_outer_359])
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
                                                                    [(lam voa_inner_m_373
                                                                    [(lam voa_inner_p_374
                                                                    [(lam lookup_fn_378
                                                                    [lookup_fn_378
                                                                    voa_inner_p_374])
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
                                                                    (lam lookup_lst_379
                                                                    [(lam lookup_empty_380
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_380
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_381
                                                                    [(lam lookup_key_382
                                                                    [(lam lookup_match_383
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_383
                                                                    (delay
                                                                    [(lam voa_amount_d_375
                                                                    [(builtin unIData)
                                                                    voa_amount_d_375])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_381]])
                                                                    (delay
                                                                    [(lam lookup_tail_384
                                                                    [lookup_self
                                                                    lookup_tail_384])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_379]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_382
                                                                    sov_name_b_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_381]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_379]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_379]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_373]])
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
                                                                    sov_policy_b_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_393]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_393]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_358]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_406]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_350]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_357
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_354]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_355
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_354]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_352]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_416]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_420]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_427]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_426]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_425]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_431]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_287
                                                                    adatum_exp_291]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_286]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_285]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_284]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_308]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_307]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_283]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_312]])
                                                                    [(builtin unConstrData)
                                                                    txout_282]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_281]])
                                                                    [(builtin unListData)
                                                                    outputs_d_280]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_319]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_318]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_317]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_323]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_303]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_302]])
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
                                                                    adatum_l_301]])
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
                                                                    adatum_l_300]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_297
                                                                    adatum_l_299]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_298
                                                                    adatum_nil_288]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_252
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_251]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_249]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_250
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_249]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_246]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_245]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_244]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_266]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_243]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_242]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_241]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_273]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_272]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_271]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_277]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_232
                                                                    [(lam txfields_226
                                                                    [(lam tl_227
                                                                    [(lam tl_228
                                                                    [(lam cto_outs_d_181
                                                                    [(lam cto_outs_l_182
                                                                    [(lam cto_walker_183
                                                                    [cto_walker_183
                                                                    cto_outs_l_182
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
                                                                    (lam cto_self_184
                                                                    (lam cto_lst_185
                                                                    (lam cto_acc_186
                                                                    [(lam cto_empty_200
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_200
                                                                    (delay
                                                                    cto_acc_186)
                                                                    (delay
                                                                    [(lam cto_head_189
                                                                    [(lam pair_221
                                                                    [(lam cto_toflds_190
                                                                    [(lam cto_addr_191
                                                                    [(lam pair_217
                                                                    [(lam cto_aflds_192
                                                                    [(lam cto_cred_193
                                                                    [(lam cto_cpair_194
                                                                    [(lam cto_ctag_195
                                                                    [(lam cto_isscr_201
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_201
                                                                    (delay
                                                                    [(lam cto_cflds_196
                                                                    [(lam cto_hash_197
                                                                    [(lam cto_hashe_202
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_202
                                                                    (delay
                                                                    [(lam cto_acc1_198
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc1_198])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_186
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_197
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_196]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_194]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_195
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_194]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_192]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_217]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_221]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_189]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_185]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_185]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_181]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_228]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_227]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_226]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_232]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam y_145_int_147
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_145_int_147])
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
                                                                    [(lam x_136_int_139
                                                                    [(lam y_137_int_140
                                                                    [(builtin subtractInteger)
                                                                    x_136_int_139
                                                                    y_137_int_140])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]])
                                                                    [(lam x_128_int_131
                                                                    [(lam y_129_int_132
                                                                    [(builtin subtractInteger)
                                                                    x_128_int_131
                                                                    y_129_int_132])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]])]))
                                                                    [(lam x_115_int_118
                                                                    [(lam y_116_int_119
                                                                    [(builtin multiplyInteger)
                                                                    x_115_int_118
                                                                    y_116_int_119])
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
                                                                    POOL_DATUM]]]]]]]]])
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
                                                                    [(lam x_107_int_110
                                                                    [(lam y_108_int_111
                                                                    [(builtin multiplyInteger)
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]])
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
                                                                    POOL_REDEEMER]]]]]]]])]))]))]))]))]))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_169
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_169
                                                                    (con integer 2)])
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
                                                                    [(lam x_149_int_153
                                                                    [(lam gt_result_154
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_154
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_149_int_153]])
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
                                                                    POOL_REDEEMER]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SUPPLY_uw_164
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_239
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_239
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
                                                                    [(lam pair_277
                                                                    [(lam txfields_271
                                                                    [(lam tl_272
                                                                    [(lam tl_273
                                                                    [(lam ash_outs_d_241
                                                                    [(lam ash_outs_l_242
                                                                    [(lam ash_out_243
                                                                    [(lam pair_266
                                                                    [(lam ash_out_fields_244
                                                                    [(lam ash_addr_245
                                                                    [(lam ash_addr_pair_246
                                                                    [(lam ash_addr_fields_247
                                                                    [(lam ash_pc_248
                                                                    [(lam ash_pc_pair_249
                                                                    [(lam ash_pc_tag_250
                                                                    [(lam ash_is_script_253
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_253
                                                                    (delay
                                                                    [(lam ash_pc_fields_251
                                                                    [(lam ash_hash_252
                                                                    [(lam ash_hash_eq_254
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_254
                                                                    (delay
                                                                    [(lam adatum_f_297
                                                                    [(lam adatum_f_298
                                                                    [(lam adatum_nil_288
                                                                    [(lam adatum_l_299
                                                                    [(lam adatum_l_300
                                                                    [(lam adatum_l_301
                                                                    [(lam adatum_l_302
                                                                    [(lam adatum_l_303
                                                                    [(lam adatum_exp_291
                                                                    [(lam pair_323
                                                                    [(lam txfields_317
                                                                    [(lam tl_318
                                                                    [(lam tl_319
                                                                    [(lam outputs_d_280
                                                                    [(lam outputs_l_281
                                                                    [(lam txout_282
                                                                    [(lam pair_312
                                                                    [(lam outfields_283
                                                                    [(lam tl_307
                                                                    [(lam tl_308
                                                                    [(lam outdatum_284
                                                                    [(lam dpair_285
                                                                    [(lam dfields_286
                                                                    [(lam adatum_287
                                                                    [(lam eq_292
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_292
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_438
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_438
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
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_492
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_492
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_455
                                                                    [(lam lookup_fn_475
                                                                    [lookup_fn_475
                                                                    voa_outer_p_455])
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
                                                                    (lam lookup_lst_476
                                                                    [(lam lookup_empty_477
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_477
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_478
                                                                    [(lam lookup_key_479
                                                                    [(lam lookup_match_480
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_480
                                                                    (delay
                                                                    [(lam voa_inner_m_456
                                                                    [(lam voa_inner_p_457
                                                                    [(lam lookup_fn_461
                                                                    [lookup_fn_461
                                                                    voa_inner_p_457])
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
                                                                    (lam lookup_lst_462
                                                                    [(lam lookup_empty_463
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_463
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_464
                                                                    [(lam lookup_key_465
                                                                    [(lam lookup_match_466
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_466
                                                                    (delay
                                                                    [(lam voa_amount_d_458
                                                                    [(builtin unIData)
                                                                    voa_amount_d_458])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_464]])
                                                                    (delay
                                                                    [(lam lookup_tail_467
                                                                    [lookup_self
                                                                    lookup_tail_467])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_462]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_465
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
                                                                    lookup_head_p_464]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_462]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_462]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_456]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_478]])
                                                                    (delay
                                                                    [(lam lookup_tail_481
                                                                    [lookup_self
                                                                    lookup_tail_481])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_476]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_479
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
                                                                    lookup_head_p_478]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_476]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_476]]))]])
                                                                    [(lam pair_452
                                                                    [(lam txfields_442
                                                                    [(lam tl_443
                                                                    [(lam tl_444
                                                                    [(lam tl_445
                                                                    [(lam tl_446
                                                                    [(lam vom_mint_d_439
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_439])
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
                                                                    txfields_442]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_452]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_347
                                                                    [(lam sov_name_b_348
                                                                    [(lam pair_431
                                                                    [(lam txfields_425
                                                                    [(lam tl_426
                                                                    [(lam tl_427
                                                                    [(lam sov_outs_d_339
                                                                    [(lam sov_outs_l_340
                                                                    [(lam sov_walker_341
                                                                    [sov_walker_341
                                                                    sov_outs_l_340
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
                                                                    (lam sov_self_342
                                                                    (lam sov_lst_343
                                                                    (lam sov_acc_344
                                                                    [(lam sov_empty_363
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_363
                                                                    (delay
                                                                    sov_acc_344)
                                                                    (delay
                                                                    [(lam sov_head_349
                                                                    [(lam pair_420
                                                                    [(lam sov_toflds_350
                                                                    [(lam sov_addr_351
                                                                    [(lam pair_416
                                                                    [(lam sov_aflds_352
                                                                    [(lam sov_cred_353
                                                                    [(lam sov_cpair_354
                                                                    [(lam sov_ctag_355
                                                                    [(lam sov_isscr_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_364
                                                                    (delay
                                                                    [(lam sov_cflds_356
                                                                    [(lam sov_ahash_357
                                                                    [(lam sov_hashe_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_365
                                                                    (delay
                                                                    [(lam tl_406
                                                                    [(lam sov_val_358
                                                                    [(lam sov_outer_359
                                                                    [(lam sov_amt_360
                                                                    [(lam sov_acc1_361
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc1_361])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_344
                                                                    sov_amt_360]])
                                                                    [(lam lookup_fn_392
                                                                    [lookup_fn_392
                                                                    sov_outer_359])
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
                                                                    [(lam voa_inner_m_373
                                                                    [(lam voa_inner_p_374
                                                                    [(lam lookup_fn_378
                                                                    [lookup_fn_378
                                                                    voa_inner_p_374])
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
                                                                    (lam lookup_lst_379
                                                                    [(lam lookup_empty_380
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_380
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_381
                                                                    [(lam lookup_key_382
                                                                    [(lam lookup_match_383
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_383
                                                                    (delay
                                                                    [(lam voa_amount_d_375
                                                                    [(builtin unIData)
                                                                    voa_amount_d_375])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_381]])
                                                                    (delay
                                                                    [(lam lookup_tail_384
                                                                    [lookup_self
                                                                    lookup_tail_384])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_379]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_382
                                                                    sov_name_b_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_381]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_379]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_379]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_373]])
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
                                                                    sov_policy_b_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_393]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_393]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_358]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_406]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_350]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_357
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_354]])
                                                                    (delay
                                                                    [(lam sov_tail_362
                                                                    [sov_self_342
                                                                    sov_tail_362
                                                                    sov_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_355
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_354]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_352]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_416]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_420]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_427]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_426]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_425]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_431]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_287
                                                                    adatum_exp_291]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_286]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_285]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_284]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_308]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_307]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_283]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_312]])
                                                                    [(builtin unConstrData)
                                                                    txout_282]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_281]])
                                                                    [(builtin unListData)
                                                                    outputs_d_280]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_319]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_318]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_317]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_323]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_303]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_302]])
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
                                                                    adatum_l_301]])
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
                                                                    adatum_l_300]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_297
                                                                    adatum_l_299]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_298
                                                                    adatum_nil_288]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SUPPLY_uw_164]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_252
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_251]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_249]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_250
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_249]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_248]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_247]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_246]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_245]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_244]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_266]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_243]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_242]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_241]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_273]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_272]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_271]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_277]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_232
                                                                    [(lam txfields_226
                                                                    [(lam tl_227
                                                                    [(lam tl_228
                                                                    [(lam cto_outs_d_181
                                                                    [(lam cto_outs_l_182
                                                                    [(lam cto_walker_183
                                                                    [cto_walker_183
                                                                    cto_outs_l_182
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
                                                                    (lam cto_self_184
                                                                    (lam cto_lst_185
                                                                    (lam cto_acc_186
                                                                    [(lam cto_empty_200
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_200
                                                                    (delay
                                                                    cto_acc_186)
                                                                    (delay
                                                                    [(lam cto_head_189
                                                                    [(lam pair_221
                                                                    [(lam cto_toflds_190
                                                                    [(lam cto_addr_191
                                                                    [(lam pair_217
                                                                    [(lam cto_aflds_192
                                                                    [(lam cto_cred_193
                                                                    [(lam cto_cpair_194
                                                                    [(lam cto_ctag_195
                                                                    [(lam cto_isscr_201
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_201
                                                                    (delay
                                                                    [(lam cto_cflds_196
                                                                    [(lam cto_hash_197
                                                                    [(lam cto_hashe_202
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_202
                                                                    (delay
                                                                    [(lam cto_acc1_198
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc1_198])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_186
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_197
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_196]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_194]])
                                                                    (delay
                                                                    [(lam cto_tail_199
                                                                    [cto_self_184
                                                                    cto_tail_199
                                                                    cto_acc_186])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_185]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_195
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_194]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_193]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_192]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_217]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_191]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_190]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_221]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_189]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_185]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_185]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_181]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_228]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_227]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_226]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_232]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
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
                                                                    POOL_DATUM]]]]]]]]])
                                                                    [(lam x_157_int_160
                                                                    [(lam y_158_int_161
                                                                    [(builtin addInteger)
                                                                    x_157_int_160
                                                                    y_158_int_161])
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
                                                                    POOL_REDEEMER]]]]]]]])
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
                                                                    POOL_DATUM]]]]]]]]])]))
                                                               (delay (error))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe99999999)]])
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