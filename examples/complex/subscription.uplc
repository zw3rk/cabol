(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam SUB_CONTEXT
           [(lam v3_ctx_tail1
              [(lam SUB_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam SUB_DATUM
                                            [(lam SUB_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_678
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_678
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             SUB_REDEEMER]]]]]
                                                   (delay
                                                     [(lam ignore_471
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam x_34_int_38
                                                               [(lam gt_result_39
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_39
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin lessThanInteger)
                                                                   (con integer 0)
                                                                   x_34_int_38]])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SUB_REDEEMER]]]]]]
                                                            (delay (error))
                                                            (delay
                                                              [(lam WS_CLAIM_DURATION
                                                                 [(lam WS_EARLIEST_CLAIM
                                                                    [(lam WS_NOW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_NOW
                                                                    WS_EARLIEST_CLAIM]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_CLAIM_AMOUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_96_int_99
                                                                    [(builtin lessThanInteger)
                                                                    y_96_int_99
                                                                    WS_CLAIM_AMOUNT])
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
                                                                    SUB_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID
                                                                    WS_CLAIM_AMOUNT]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_268
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_268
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
                                                                    [(lam pair_306
                                                                    [(lam txfields_300
                                                                    [(lam tl_301
                                                                    [(lam tl_302
                                                                    [(lam ash_outs_d_270
                                                                    [(lam ash_outs_l_271
                                                                    [(lam ash_out_272
                                                                    [(lam pair_295
                                                                    [(lam ash_out_fields_273
                                                                    [(lam ash_addr_274
                                                                    [(lam ash_addr_pair_275
                                                                    [(lam ash_addr_fields_276
                                                                    [(lam ash_pc_277
                                                                    [(lam ash_pc_pair_278
                                                                    [(lam ash_pc_tag_279
                                                                    [(lam ash_is_script_282
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_282
                                                                    (delay
                                                                    [(lam ash_pc_fields_280
                                                                    [(lam ash_hash_281
                                                                    [(lam ash_hash_eq_283
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_283
                                                                    (delay
                                                                    [(lam adatum_f_327
                                                                    [(lam adatum_f_328
                                                                    [(lam adatum_nil_317
                                                                    [(lam adatum_l_329
                                                                    [(lam adatum_l_330
                                                                    [(lam adatum_l_331
                                                                    [(lam adatum_l_332
                                                                    [(lam adatum_l_333
                                                                    [(lam adatum_l_334
                                                                    [(lam adatum_exp_320
                                                                    [(lam pair_354
                                                                    [(lam txfields_348
                                                                    [(lam tl_349
                                                                    [(lam tl_350
                                                                    [(lam outputs_d_309
                                                                    [(lam outputs_l_310
                                                                    [(lam txout_311
                                                                    [(lam pair_343
                                                                    [(lam outfields_312
                                                                    [(lam tl_338
                                                                    [(lam tl_339
                                                                    [(lam outdatum_313
                                                                    [(lam dpair_314
                                                                    [(lam dfields_315
                                                                    [(lam adatum_316
                                                                    [(lam eq_321
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_321
                                                                    (delay
                                                                    [(lam WS_OUT_LOVELACE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_470
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_470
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
                                                                    [(lam sov_policy_b_379
                                                                    [(lam sov_name_b_380
                                                                    [(lam pair_463
                                                                    [(lam txfields_457
                                                                    [(lam tl_458
                                                                    [(lam tl_459
                                                                    [(lam sov_outs_d_371
                                                                    [(lam sov_outs_l_372
                                                                    [(lam sov_walker_373
                                                                    [sov_walker_373
                                                                    sov_outs_l_372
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
                                                                    (lam sov_self_374
                                                                    (lam sov_lst_375
                                                                    (lam sov_acc_376
                                                                    [(lam sov_empty_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_395
                                                                    (delay
                                                                    sov_acc_376)
                                                                    (delay
                                                                    [(lam sov_head_381
                                                                    [(lam pair_452
                                                                    [(lam sov_toflds_382
                                                                    [(lam sov_addr_383
                                                                    [(lam pair_448
                                                                    [(lam sov_aflds_384
                                                                    [(lam sov_cred_385
                                                                    [(lam sov_cpair_386
                                                                    [(lam sov_ctag_387
                                                                    [(lam sov_isscr_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_396
                                                                    (delay
                                                                    [(lam sov_cflds_388
                                                                    [(lam sov_ahash_389
                                                                    [(lam sov_hashe_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_397
                                                                    (delay
                                                                    [(lam tl_438
                                                                    [(lam sov_val_390
                                                                    [(lam sov_outer_391
                                                                    [(lam sov_amt_392
                                                                    [(lam sov_acc1_393
                                                                    [(lam sov_tail_394
                                                                    [sov_self_374
                                                                    sov_tail_394
                                                                    sov_acc1_393])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_375]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_376
                                                                    sov_amt_392]])
                                                                    [(lam lookup_fn_424
                                                                    [lookup_fn_424
                                                                    sov_outer_391])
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
                                                                    (lam lookup_lst_425
                                                                    [(lam lookup_empty_426
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_426
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_427
                                                                    [(lam lookup_key_428
                                                                    [(lam lookup_match_429
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_429
                                                                    (delay
                                                                    [(lam voa_inner_m_405
                                                                    [(lam voa_inner_p_406
                                                                    [(lam lookup_fn_410
                                                                    [lookup_fn_410
                                                                    voa_inner_p_406])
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
                                                                    (lam lookup_lst_411
                                                                    [(lam lookup_empty_412
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_412
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_413
                                                                    [(lam lookup_key_414
                                                                    [(lam lookup_match_415
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_415
                                                                    (delay
                                                                    [(lam voa_amount_d_407
                                                                    [(builtin unIData)
                                                                    voa_amount_d_407])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_413]])
                                                                    (delay
                                                                    [(lam lookup_tail_416
                                                                    [lookup_self
                                                                    lookup_tail_416])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_411]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_414
                                                                    sov_name_b_380]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_413]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_411]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_411]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_405]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_427]])
                                                                    (delay
                                                                    [(lam lookup_tail_430
                                                                    [lookup_self
                                                                    lookup_tail_430])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_425]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_428
                                                                    sov_policy_b_379]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_427]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_425]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_425]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_390]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_438]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_382]])
                                                                    (delay
                                                                    [(lam sov_tail_394
                                                                    [sov_self_374
                                                                    sov_tail_394
                                                                    sov_acc_376])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_375]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_389
                                                                    SUB_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_388]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_386]])
                                                                    (delay
                                                                    [(lam sov_tail_394
                                                                    [sov_self_374
                                                                    sov_tail_394
                                                                    sov_acc_376])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_375]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_387
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_386]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_385]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_384]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_448]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_383]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_382]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_452]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_381]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_375]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_375]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_371]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_459]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_458]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_457]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_463]])
                                                                    [(builtin unConstrData)
                                                                    SUB_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_316
                                                                    adatum_exp_320]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_315]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_314]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_313]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_339]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_338]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_312]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_343]])
                                                                    [(builtin unConstrData)
                                                                    txout_311]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_310]])
                                                                    [(builtin unListData)
                                                                    outputs_d_309]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_350]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_349]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_354]])
                                                                    [(builtin unConstrData)
                                                                    SUB_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_334]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SUB_DATUM]]]
                                                                    adatum_l_333]])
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
                                                                    SUB_DATUM]]]]
                                                                    adatum_l_332]])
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
                                                                    SUB_DATUM]]]]]
                                                                    adatum_l_331]])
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
                                                                    SUB_DATUM]]]]]]
                                                                    adatum_l_330]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_327
                                                                    adatum_l_329]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_328
                                                                    adatum_nil_317]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    [(builtin iData)
                                                                    WS_EARLIEST_CLAIM]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_281
                                                                    SUB_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_280]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_278]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_279
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_278]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_277]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_276]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_275]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_274]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_273]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_295]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_272]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_271]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_270]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_302]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_301]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_300]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_306]])
                                                                    [(builtin unConstrData)
                                                                    SUB_CONTEXT]])]))
                                                                    [(lam pair_261
                                                                    [(lam txfields_255
                                                                    [(lam tl_256
                                                                    [(lam tl_257
                                                                    [(lam cto_outs_d_210
                                                                    [(lam cto_outs_l_211
                                                                    [(lam cto_walker_212
                                                                    [cto_walker_212
                                                                    cto_outs_l_211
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
                                                                    (lam cto_self_213
                                                                    (lam cto_lst_214
                                                                    (lam cto_acc_215
                                                                    [(lam cto_empty_229
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_229
                                                                    (delay
                                                                    cto_acc_215)
                                                                    (delay
                                                                    [(lam cto_head_218
                                                                    [(lam pair_250
                                                                    [(lam cto_toflds_219
                                                                    [(lam cto_addr_220
                                                                    [(lam pair_246
                                                                    [(lam cto_aflds_221
                                                                    [(lam cto_cred_222
                                                                    [(lam cto_cpair_223
                                                                    [(lam cto_ctag_224
                                                                    [(lam cto_isscr_230
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_230
                                                                    (delay
                                                                    [(lam cto_cflds_225
                                                                    [(lam cto_hash_226
                                                                    [(lam cto_hashe_231
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_231
                                                                    (delay
                                                                    [(lam cto_acc1_227
                                                                    [(lam cto_tail_228
                                                                    [cto_self_213
                                                                    cto_tail_228
                                                                    cto_acc1_227])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_214]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_215
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_228
                                                                    [cto_self_213
                                                                    cto_tail_228
                                                                    cto_acc_215])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_214]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_226
                                                                    SUB_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_225]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_223]])
                                                                    (delay
                                                                    [(lam cto_tail_228
                                                                    [cto_self_213
                                                                    cto_tail_228
                                                                    cto_acc_215])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_214]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_224
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_223]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_222]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_221]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_246]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_220]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_219]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_250]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_218]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_214]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_214]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_210]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_257]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_256]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_255]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_261]])
                                                                    [(builtin unConstrData)
                                                                    SUB_CONTEXT]]])
                                                                    [(lam x_205_int_208
                                                                    [(builtin subtractInteger)
                                                                    x_205_int_208
                                                                    WS_CLAIM_AMOUNT])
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
                                                                    SUB_DATUM]]]]]]]]]]])]))
                                                                    [(lam vpp_policy_b_113
                                                                    [(lam vpp_name_b_114
                                                                    [(lam pair_197
                                                                    [(lam txfields_191
                                                                    [(lam tl_192
                                                                    [(lam tl_193
                                                                    [(lam vpp_outs_d_105
                                                                    [(lam vpp_outs_l_106
                                                                    [(lam vpp_walker_107
                                                                    [vpp_walker_107
                                                                    vpp_outs_l_106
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
                                                                    (lam vpp_self_108
                                                                    (lam vpp_lst_109
                                                                    (lam vpp_acc_110
                                                                    [(lam vpp_empty_129
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_129
                                                                    (delay
                                                                    vpp_acc_110)
                                                                    (delay
                                                                    [(lam vpp_head_115
                                                                    [(lam pair_186
                                                                    [(lam vpp_oflds_116
                                                                    [(lam vpp_addr_117
                                                                    [(lam pair_182
                                                                    [(lam vpp_aflds_118
                                                                    [(lam vpp_cred_119
                                                                    [(lam vpp_cpair_120
                                                                    [(lam vpp_ctag_121
                                                                    [(lam vpp_ispk_130
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_130
                                                                    (delay
                                                                    [(lam vpp_cflds_122
                                                                    [(lam vpp_apkh_123
                                                                    [(lam vpp_match_131
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_131
                                                                    (delay
                                                                    [(lam tl_172
                                                                    [(lam vpp_val_124
                                                                    [(lam vpp_outer_125
                                                                    [(lam vpp_amt_126
                                                                    [(lam vpp_acc1_127
                                                                    [(lam vpp_tail_128
                                                                    [vpp_self_108
                                                                    vpp_tail_128
                                                                    vpp_acc1_127])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_109]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_110
                                                                    vpp_amt_126]])
                                                                    [(lam lookup_fn_158
                                                                    [lookup_fn_158
                                                                    vpp_outer_125])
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
                                                                    (lam lookup_lst_159
                                                                    [(lam lookup_empty_160
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_160
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_161
                                                                    [(lam lookup_key_162
                                                                    [(lam lookup_match_163
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_163
                                                                    (delay
                                                                    [(lam voa_inner_m_139
                                                                    [(lam voa_inner_p_140
                                                                    [(lam lookup_fn_144
                                                                    [lookup_fn_144
                                                                    voa_inner_p_140])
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
                                                                    (lam lookup_lst_145
                                                                    [(lam lookup_empty_146
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_146
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_147
                                                                    [(lam lookup_key_148
                                                                    [(lam lookup_match_149
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_149
                                                                    (delay
                                                                    [(lam voa_amount_d_141
                                                                    [(builtin unIData)
                                                                    voa_amount_d_141])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_147]])
                                                                    (delay
                                                                    [(lam lookup_tail_150
                                                                    [lookup_self
                                                                    lookup_tail_150])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_145]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_148
                                                                    vpp_name_b_114]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_147]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_145]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_145]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_139]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_161]])
                                                                    (delay
                                                                    [(lam lookup_tail_164
                                                                    [lookup_self
                                                                    lookup_tail_164])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_159]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_162
                                                                    vpp_policy_b_113]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_161]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_159]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_159]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_124]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_172]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_116]])
                                                                    (delay
                                                                    [(lam vpp_tail_128
                                                                    [vpp_self_108
                                                                    vpp_tail_128
                                                                    vpp_acc_110])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_109]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_123
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SUB_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_122]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_120]])
                                                                    (delay
                                                                    [(lam vpp_tail_128
                                                                    [vpp_self_108
                                                                    vpp_tail_128
                                                                    vpp_acc_110])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_109]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_121
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_120]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_119]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_118]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_182]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_117]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_116]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_186]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_115]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_109]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_109]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_105]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_193]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_192]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_191]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_197]])
                                                                    [(builtin unConstrData)
                                                                    SUB_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam x_88_int_91
                                                                    [(lam y_89_int_92
                                                                    [(builtin multiplyInteger)
                                                                    x_88_int_91
                                                                    y_89_int_92])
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
                                                                    SUB_DATUM]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SUB_REDEEMER]]]]]]])]))
                                                                    [(lam vf_ctx_pair
                                                                    [(lam vf_ctx_fields
                                                                    [(lam tl_66
                                                                    [(lam tl_67
                                                                    [(lam tl_68
                                                                    [(lam tl_69
                                                                    [(lam tl_70
                                                                    [(lam tl_71
                                                                    [(lam tl_72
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
                                                                    tl_72]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_71]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_70]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_69]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_68]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_67]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_66]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    SUB_CONTEXT]]])
                                                                   [(lam x_50_int_53
                                                                    [(builtin addInteger)
                                                                    x_50_int_53
                                                                    WS_CLAIM_DURATION])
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
                                                                    SUB_DATUM]]]]]]]]]])
                                                                [(lam x_42_int_45
                                                                   [(lam y_43_int_46
                                                                    [(builtin multiplyInteger)
                                                                    x_42_int_45
                                                                    y_43_int_46])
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
                                                                    SUB_DATUM]]]]]]])
                                                                  [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SUB_REDEEMER]]]]]]])]))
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
                                                                    SUB_DATUM]]]])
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
                                                           SUB_CONTEXT]]])
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_673
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_673
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   SUB_REDEEMER]]]]]
                                                         (delay
                                                           [(lam ignore_669
                                                              [(lam WS_OUT_COUNT
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_563
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_563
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
                                                                    [(lam WS_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_664_int_667
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID
                                                                    y_664_int_667])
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
                                                                    SUB_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_576
                                                                    [(lam vpp_name_b_577
                                                                    [(lam pair_660
                                                                    [(lam txfields_654
                                                                    [(lam tl_655
                                                                    [(lam tl_656
                                                                    [(lam vpp_outs_d_568
                                                                    [(lam vpp_outs_l_569
                                                                    [(lam vpp_walker_570
                                                                    [vpp_walker_570
                                                                    vpp_outs_l_569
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
                                                                    (lam vpp_self_571
                                                                    (lam vpp_lst_572
                                                                    (lam vpp_acc_573
                                                                    [(lam vpp_empty_592
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_592
                                                                    (delay
                                                                    vpp_acc_573)
                                                                    (delay
                                                                    [(lam vpp_head_578
                                                                    [(lam pair_649
                                                                    [(lam vpp_oflds_579
                                                                    [(lam vpp_addr_580
                                                                    [(lam pair_645
                                                                    [(lam vpp_aflds_581
                                                                    [(lam vpp_cred_582
                                                                    [(lam vpp_cpair_583
                                                                    [(lam vpp_ctag_584
                                                                    [(lam vpp_ispk_593
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_593
                                                                    (delay
                                                                    [(lam vpp_cflds_585
                                                                    [(lam vpp_apkh_586
                                                                    [(lam vpp_match_594
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_594
                                                                    (delay
                                                                    [(lam tl_635
                                                                    [(lam vpp_val_587
                                                                    [(lam vpp_outer_588
                                                                    [(lam vpp_amt_589
                                                                    [(lam vpp_acc1_590
                                                                    [(lam vpp_tail_591
                                                                    [vpp_self_571
                                                                    vpp_tail_591
                                                                    vpp_acc1_590])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_572]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_573
                                                                    vpp_amt_589]])
                                                                    [(lam lookup_fn_621
                                                                    [lookup_fn_621
                                                                    vpp_outer_588])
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
                                                                    (lam lookup_lst_622
                                                                    [(lam lookup_empty_623
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_623
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_624
                                                                    [(lam lookup_key_625
                                                                    [(lam lookup_match_626
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_626
                                                                    (delay
                                                                    [(lam voa_inner_m_602
                                                                    [(lam voa_inner_p_603
                                                                    [(lam lookup_fn_607
                                                                    [lookup_fn_607
                                                                    voa_inner_p_603])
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
                                                                    (lam lookup_lst_608
                                                                    [(lam lookup_empty_609
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_609
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_610
                                                                    [(lam lookup_key_611
                                                                    [(lam lookup_match_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_612
                                                                    (delay
                                                                    [(lam voa_amount_d_604
                                                                    [(builtin unIData)
                                                                    voa_amount_d_604])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_610]])
                                                                    (delay
                                                                    [(lam lookup_tail_613
                                                                    [lookup_self
                                                                    lookup_tail_613])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_608]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_611
                                                                    vpp_name_b_577]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_610]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_608]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_608]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_602]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_624]])
                                                                    (delay
                                                                    [(lam lookup_tail_627
                                                                    [lookup_self
                                                                    lookup_tail_627])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_622]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_625
                                                                    vpp_policy_b_576]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_624]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_622]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_622]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_587]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_635]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_579]])
                                                                    (delay
                                                                    [(lam vpp_tail_591
                                                                    [vpp_self_571
                                                                    vpp_tail_591
                                                                    vpp_acc_573])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_572]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_586
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SUB_DATUM]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_585]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_583]])
                                                                    (delay
                                                                    [(lam vpp_tail_591
                                                                    [vpp_self_571
                                                                    vpp_tail_591
                                                                    vpp_acc_573])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_572]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_584
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_583]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_582]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_581]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_645]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_580]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_579]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_649]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_578]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_572]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_572]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_568]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_656]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_655]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_654]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_660]])
                                                                    [(builtin unConstrData)
                                                                    SUB_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                [(lam pair_556
                                                                   [(lam txfields_550
                                                                    [(lam tl_551
                                                                    [(lam tl_552
                                                                    [(lam cto_outs_d_505
                                                                    [(lam cto_outs_l_506
                                                                    [(lam cto_walker_507
                                                                    [cto_walker_507
                                                                    cto_outs_l_506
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
                                                                    (lam cto_self_508
                                                                    (lam cto_lst_509
                                                                    (lam cto_acc_510
                                                                    [(lam cto_empty_524
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_524
                                                                    (delay
                                                                    cto_acc_510)
                                                                    (delay
                                                                    [(lam cto_head_513
                                                                    [(lam pair_545
                                                                    [(lam cto_toflds_514
                                                                    [(lam cto_addr_515
                                                                    [(lam pair_541
                                                                    [(lam cto_aflds_516
                                                                    [(lam cto_cred_517
                                                                    [(lam cto_cpair_518
                                                                    [(lam cto_ctag_519
                                                                    [(lam cto_isscr_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_525
                                                                    (delay
                                                                    [(lam cto_cflds_520
                                                                    [(lam cto_hash_521
                                                                    [(lam cto_hashe_526
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_526
                                                                    (delay
                                                                    [(lam cto_acc1_522
                                                                    [(lam cto_tail_523
                                                                    [cto_self_508
                                                                    cto_tail_523
                                                                    cto_acc1_522])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_509]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_510
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_523
                                                                    [cto_self_508
                                                                    cto_tail_523
                                                                    cto_acc_510])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_509]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_521
                                                                    SUB_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_520]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_518]])
                                                                    (delay
                                                                    [(lam cto_tail_523
                                                                    [cto_self_508
                                                                    cto_tail_523
                                                                    cto_acc_510])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_509]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_519
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_518]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_517]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_516]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_541]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_515]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_514]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_545]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_509]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_509]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_505]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_552]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_551]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_550]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_556]])
                                                                  [(builtin unConstrData)
                                                                    SUB_CONTEXT]]])
                                                             [(lam pair_502
                                                                [(lam txfields_484
                                                                   [(lam tl_485
                                                                    [(lam tl_486
                                                                    [(lam tl_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam tl_490
                                                                    [(lam tl_491
                                                                    [(lam tl_492
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_474
                                                                    [check_sig_474
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    SUB_DATUM]]]]])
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
                                                                    (lam sigs_472
                                                                    (lam pkh_473
                                                                    [(lam empty_476
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_476
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_478
                                                                    [(lam match_480
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_480
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_482
                                                                    [self
                                                                    rest_482
                                                                    pkh_473])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_472]])]))
                                                                    [(builtin equalsData)
                                                                    sig_478
                                                                    pkh_473]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_472]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_472]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_492]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_491]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_490]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_487]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_486]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_485]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_484]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_502]])
                                                               [(builtin unConstrData)
                                                                 SUB_CONTEXT]]])
                                                         (delay (error))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe55ab15001f)]])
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