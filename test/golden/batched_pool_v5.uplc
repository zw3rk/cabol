(program 1.0.0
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
                                               [(lam ORDER_SCRIPT
                                                  [(lam WS_IN_A
                                                     [(lam WS_IN_B
                                                        [(lam WS_DELTA_A
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam eq_result_219
                                                                  (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_219
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                 [(builtin equalsInteger)
                                                                   WS_IN_A
                                                                   WS_DELTA_A]]
                                                               (delay (error))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_224
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_224
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_IN_B
                                                                    (con integer 0)]]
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
                                                                    [(lam WS_OUT_A
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_307_int_310
                                                                    [(lam eq_result_311
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_311
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_A
                                                                    y_307_int_310]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_OUT_B
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_375_int_378
                                                                    [(lam eq_result_379
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_379
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_OUT_B
                                                                    y_375_int_378]])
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
                                                                    [(lam pair_418
                                                                    [(lam txfields_412
                                                                    [(lam tl_413
                                                                    [(lam tl_414
                                                                    [(lam ash_outs_d_382
                                                                    [(lam ash_outs_l_383
                                                                    [(lam ash_out_384
                                                                    [(lam pair_407
                                                                    [(lam ash_out_fields_385
                                                                    [(lam ash_addr_386
                                                                    [(lam ash_addr_pair_387
                                                                    [(lam ash_addr_fields_388
                                                                    [(lam ash_pc_389
                                                                    [(lam ash_pc_pair_390
                                                                    [(lam ash_pc_tag_391
                                                                    [(lam ash_is_script_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_394
                                                                    (delay
                                                                    [(lam ash_pc_fields_392
                                                                    [(lam ash_hash_393
                                                                    [(lam ash_hash_eq_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_395
                                                                    (delay
                                                                    [(lam adatum_nil_429
                                                                    [(lam adatum_l_437
                                                                    [(lam adatum_l_438
                                                                    [(lam adatum_exp_432
                                                                    [(lam pair_458
                                                                    [(lam txfields_452
                                                                    [(lam tl_453
                                                                    [(lam tl_454
                                                                    [(lam outputs_d_421
                                                                    [(lam outputs_l_422
                                                                    [(lam txout_423
                                                                    [(lam pair_447
                                                                    [(lam outfields_424
                                                                    [(lam tl_442
                                                                    [(lam tl_443
                                                                    [(lam outdatum_425
                                                                    [(lam dpair_426
                                                                    [(lam dfields_427
                                                                    [(lam adatum_428
                                                                    [(lam eq_433
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_433
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_428
                                                                    adatum_exp_432]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_427]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_426]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_425]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_443]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_442]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_424]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_447]])
                                                                    [(builtin unConstrData)
                                                                    txout_423]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_422]])
                                                                    [(builtin unListData)
                                                                    outputs_d_421]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_454]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_453]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_452]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_458]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_438]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]
                                                                    adatum_l_437]])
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
                                                                    POOL_REDEEMER]]]]
                                                                    adatum_nil_429]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_393
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_392]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_390]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_391
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_390]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_389]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_388]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_387]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_386]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_385]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_407]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_383]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_414]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_413]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_412]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_418]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam voa_outer_p_341
                                                                    [(lam lookup_fn_361
                                                                    [lookup_fn_361
                                                                    voa_outer_p_341])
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
                                                                    (lam lookup_lst_362
                                                                    [(lam lookup_empty_363
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_363
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_364
                                                                    [(lam lookup_key_365
                                                                    [(lam lookup_match_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_366
                                                                    (delay
                                                                    [(lam voa_inner_m_342
                                                                    [(lam voa_inner_p_343
                                                                    [(lam lookup_fn_347
                                                                    [lookup_fn_347
                                                                    voa_inner_p_343])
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
                                                                    (lam lookup_lst_348
                                                                    [(lam lookup_empty_349
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_349
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_350
                                                                    [(lam lookup_key_351
                                                                    [(lam lookup_match_352
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_352
                                                                    (delay
                                                                    [(lam voa_amount_d_344
                                                                    [(builtin unIData)
                                                                    voa_amount_d_344])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_350]])
                                                                    (delay
                                                                    [(lam lookup_tail_353
                                                                    [lookup_self
                                                                    lookup_tail_353])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_348]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_351
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_350]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_348]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_348]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_342]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_364]])
                                                                    (delay
                                                                    [(lam lookup_tail_367
                                                                    [lookup_self
                                                                    lookup_tail_367])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_362]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_365
                                                                    [(builtin bData)
                                                                    (con bytestring #42424242424242424242424242424242424242424242424242424242)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_364]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_362]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_362]]))]])
                                                                    [(lam pair_338
                                                                    [(lam txfields_332
                                                                    [(lam tl_333
                                                                    [(lam tl_334
                                                                    [(lam voa_outs_d_317
                                                                    [(lam voa_outs_l_318
                                                                    [(lam voa_out_319
                                                                    [(lam pair_327
                                                                    [(lam voa_out_fields_320
                                                                    [(lam tl_324
                                                                    [(lam voa_out_value_321
                                                                    [(builtin unMapData)
                                                                    voa_out_value_321])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_324]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_out_fields_320]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_327]])
                                                                    [(builtin unConstrData)
                                                                    voa_out_319]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    voa_outs_l_318]])
                                                                    [(builtin unListData)
                                                                    voa_outs_d_317]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_334]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_333]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_332]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_338]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_273
                                                                    [(lam lookup_fn_293
                                                                    [lookup_fn_293
                                                                    voa_outer_p_273])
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
                                                                    (lam lookup_lst_294
                                                                    [(lam lookup_empty_295
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_295
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_296
                                                                    [(lam lookup_key_297
                                                                    [(lam lookup_match_298
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_298
                                                                    (delay
                                                                    [(lam voa_inner_m_274
                                                                    [(lam voa_inner_p_275
                                                                    [(lam lookup_fn_279
                                                                    [lookup_fn_279
                                                                    voa_inner_p_275])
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
                                                                    (lam lookup_lst_280
                                                                    [(lam lookup_empty_281
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_281
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_282
                                                                    [(lam lookup_key_283
                                                                    [(lam lookup_match_284
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_284
                                                                    (delay
                                                                    [(lam voa_amount_d_276
                                                                    [(builtin unIData)
                                                                    voa_amount_d_276])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_282]])
                                                                    (delay
                                                                    [(lam lookup_tail_285
                                                                    [lookup_self
                                                                    lookup_tail_285])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_280]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_283
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_282]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_280]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_280]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_274]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_296]])
                                                                    (delay
                                                                    [(lam lookup_tail_299
                                                                    [lookup_self
                                                                    lookup_tail_299])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_294]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_297
                                                                    [(builtin bData)
                                                                    (con bytestring #41414141414141414141414141414141414141414141414141414141)]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_296]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_294]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_294]]))]])
                                                                    [(lam pair_270
                                                                    [(lam txfields_264
                                                                    [(lam tl_265
                                                                    [(lam tl_266
                                                                    [(lam voa_outs_d_249
                                                                    [(lam voa_outs_l_250
                                                                    [(lam voa_out_251
                                                                    [(lam pair_259
                                                                    [(lam voa_out_fields_252
                                                                    [(lam tl_256
                                                                    [(lam voa_out_value_253
                                                                    [(builtin unMapData)
                                                                    voa_out_value_253])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_256]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    voa_out_fields_252]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_259]])
                                                                    [(builtin unConstrData)
                                                                    voa_out_251]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    voa_outs_l_250]])
                                                                    [(builtin unListData)
                                                                    voa_outs_d_249]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_266]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_265]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_264]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_270]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam x_234_int_237
                                                                    [(lam y_235_int_238
                                                                    [(builtin multiplyInteger)
                                                                    x_234_int_237
                                                                    y_235_int_238])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]])
                                                                    [(lam x_226_int_229
                                                                    [(lam y_227_int_230
                                                                    [(builtin multiplyInteger)
                                                                    x_226_int_229
                                                                    y_227_int_230])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]])]))]))
                                                          [(lam x_208_int_211
                                                             [(lam y_209_int_212
                                                                [(builtin subtractInteger)
                                                                  x_208_int_211
                                                                  y_209_int_212])
                                                               [(builtin unIData)
                                                                 [(force
                                                                    (builtin headList))
                                                                   [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]])
                                                            [(builtin unIData)
                                                              [(force
                                                                 (builtin headList))
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]])
                                                       [(lam siv_policy_b_116
                                                          [(lam siv_name_b_117
                                                             [(lam pair_204
                                                                [(lam txfields_202
                                                                   [(lam siv_ins_d_108
                                                                    [(lam siv_ins_l_109
                                                                    [(lam siv_walker_110
                                                                    [siv_walker_110
                                                                    siv_ins_l_109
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
                                                                    (lam siv_self_111
                                                                    (lam siv_lst_112
                                                                    (lam siv_acc_113
                                                                    [(lam siv_empty_134
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    siv_empty_134
                                                                    (delay
                                                                    siv_acc_113)
                                                                    (delay
                                                                    [(lam siv_head_118
                                                                    [(lam pair_197
                                                                    [(lam siv_iflds_119
                                                                    [(lam tl_194
                                                                    [(lam siv_txout_120
                                                                    [(lam pair_191
                                                                    [(lam siv_toflds_121
                                                                    [(lam siv_addr_122
                                                                    [(lam pair_187
                                                                    [(lam siv_aflds_123
                                                                    [(lam siv_cred_124
                                                                    [(lam siv_cpair_125
                                                                    [(lam siv_ctag_126
                                                                    [(lam siv_isscr_135
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    siv_isscr_135
                                                                    (delay
                                                                    [(lam siv_cflds_127
                                                                    [(lam siv_ahash_128
                                                                    [(lam siv_hashe_136
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    siv_hashe_136
                                                                    (delay
                                                                    [(lam tl_177
                                                                    [(lam siv_val_129
                                                                    [(lam siv_outer_130
                                                                    [(lam siv_amt_131
                                                                    [(lam siv_acc1_132
                                                                    [(lam siv_tail_133
                                                                    [siv_self_111
                                                                    siv_tail_133
                                                                    siv_acc1_132])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_lst_112]])
                                                                    [(builtin addInteger)
                                                                    siv_acc_113
                                                                    siv_amt_131]])
                                                                    [(lam lookup_fn_163
                                                                    [lookup_fn_163
                                                                    siv_outer_130])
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
                                                                    (lam lookup_lst_164
                                                                    [(lam lookup_empty_165
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_165
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_166
                                                                    [(lam lookup_key_167
                                                                    [(lam lookup_match_168
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_168
                                                                    (delay
                                                                    [(lam voa_inner_m_144
                                                                    [(lam voa_inner_p_145
                                                                    [(lam lookup_fn_149
                                                                    [lookup_fn_149
                                                                    voa_inner_p_145])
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
                                                                    (lam lookup_lst_150
                                                                    [(lam lookup_empty_151
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_151
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_152
                                                                    [(lam lookup_key_153
                                                                    [(lam lookup_match_154
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_154
                                                                    (delay
                                                                    [(lam voa_amount_d_146
                                                                    [(builtin unIData)
                                                                    voa_amount_d_146])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_152]])
                                                                    (delay
                                                                    [(lam lookup_tail_155
                                                                    [lookup_self
                                                                    lookup_tail_155])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_150]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_153
                                                                    siv_name_b_117]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_152]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_150]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_150]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_144]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_166]])
                                                                    (delay
                                                                    [(lam lookup_tail_169
                                                                    [lookup_self
                                                                    lookup_tail_169])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_164]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_167
                                                                    siv_policy_b_116]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_166]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_164]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_164]]))]]])
                                                                    [(builtin unMapData)
                                                                    siv_val_129]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_177]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_toflds_121]])
                                                                    (delay
                                                                    [(lam siv_tail_133
                                                                    [siv_self_111
                                                                    siv_tail_133
                                                                    siv_acc_113])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_lst_112]])]))
                                                                    [(builtin equalsData)
                                                                    siv_ahash_128
                                                                    ORDER_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_cflds_127]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    siv_cpair_125]])
                                                                    (delay
                                                                    [(lam siv_tail_133
                                                                    [siv_self_111
                                                                    siv_tail_133
                                                                    siv_acc_113])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_lst_112]])]))
                                                                    [(builtin equalsInteger)
                                                                    siv_ctag_126
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    siv_cpair_125]])
                                                                    [(builtin unConstrData)
                                                                    siv_cred_124]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_aflds_123]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_187]])
                                                                    [(builtin unConstrData)
                                                                    siv_addr_122]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_toflds_121]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_191]])
                                                                    [(builtin unConstrData)
                                                                    siv_txout_120]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_194]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_iflds_119]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_197]])
                                                                    [(builtin unConstrData)
                                                                    siv_head_118]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_lst_112]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    siv_lst_112]])))]])
                                                                    [(builtin unListData)
                                                                    siv_ins_d_108]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    txfields_202]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_204]])
                                                               [(builtin unConstrData)
                                                                 POOL_CONTEXT]])
                                                            [(builtin bData)
                                                              (con bytestring #5442)]])
                                                         [(builtin bData)
                                                           (con bytestring #42424242424242424242424242424242424242424242424242424242)]]])
                                                    [(lam siv_policy_b_13
                                                       [(lam siv_name_b_14
                                                          [(lam pair_101
                                                             [(lam txfields_99
                                                                [(lam siv_ins_d_5
                                                                   [(lam siv_ins_l_6
                                                                    [(lam siv_walker_7
                                                                    [siv_walker_7
                                                                    siv_ins_l_6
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
                                                                    (lam siv_self_8
                                                                    (lam siv_lst_9
                                                                    (lam siv_acc_10
                                                                    [(lam siv_empty_31
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    siv_empty_31
                                                                    (delay
                                                                    siv_acc_10)
                                                                    (delay
                                                                    [(lam siv_head_15
                                                                    [(lam pair_94
                                                                    [(lam siv_iflds_16
                                                                    [(lam tl_91
                                                                    [(lam siv_txout_17
                                                                    [(lam pair_88
                                                                    [(lam siv_toflds_18
                                                                    [(lam siv_addr_19
                                                                    [(lam pair_84
                                                                    [(lam siv_aflds_20
                                                                    [(lam siv_cred_21
                                                                    [(lam siv_cpair_22
                                                                    [(lam siv_ctag_23
                                                                    [(lam siv_isscr_32
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    siv_isscr_32
                                                                    (delay
                                                                    [(lam siv_cflds_24
                                                                    [(lam siv_ahash_25
                                                                    [(lam siv_hashe_33
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    siv_hashe_33
                                                                    (delay
                                                                    [(lam tl_74
                                                                    [(lam siv_val_26
                                                                    [(lam siv_outer_27
                                                                    [(lam siv_amt_28
                                                                    [(lam siv_acc1_29
                                                                    [(lam siv_tail_30
                                                                    [siv_self_8
                                                                    siv_tail_30
                                                                    siv_acc1_29])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_lst_9]])
                                                                    [(builtin addInteger)
                                                                    siv_acc_10
                                                                    siv_amt_28]])
                                                                    [(lam lookup_fn_60
                                                                    [lookup_fn_60
                                                                    siv_outer_27])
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
                                                                    (lam lookup_lst_61
                                                                    [(lam lookup_empty_62
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_62
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_63
                                                                    [(lam lookup_key_64
                                                                    [(lam lookup_match_65
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_65
                                                                    (delay
                                                                    [(lam voa_inner_m_41
                                                                    [(lam voa_inner_p_42
                                                                    [(lam lookup_fn_46
                                                                    [lookup_fn_46
                                                                    voa_inner_p_42])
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
                                                                    (lam lookup_lst_47
                                                                    [(lam lookup_empty_48
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_48
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_49
                                                                    [(lam lookup_key_50
                                                                    [(lam lookup_match_51
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_51
                                                                    (delay
                                                                    [(lam voa_amount_d_43
                                                                    [(builtin unIData)
                                                                    voa_amount_d_43])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_49]])
                                                                    (delay
                                                                    [(lam lookup_tail_52
                                                                    [lookup_self
                                                                    lookup_tail_52])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_47]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_50
                                                                    siv_name_b_14]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_49]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_47]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_47]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_41]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_63]])
                                                                    (delay
                                                                    [(lam lookup_tail_66
                                                                    [lookup_self
                                                                    lookup_tail_66])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_61]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_64
                                                                    siv_policy_b_13]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_63]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_61]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_61]]))]]])
                                                                    [(builtin unMapData)
                                                                    siv_val_26]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_74]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_toflds_18]])
                                                                    (delay
                                                                    [(lam siv_tail_30
                                                                    [siv_self_8
                                                                    siv_tail_30
                                                                    siv_acc_10])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_lst_9]])]))
                                                                    [(builtin equalsData)
                                                                    siv_ahash_25
                                                                    ORDER_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_cflds_24]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    siv_cpair_22]])
                                                                    (delay
                                                                    [(lam siv_tail_30
                                                                    [siv_self_8
                                                                    siv_tail_30
                                                                    siv_acc_10])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_lst_9]])]))
                                                                    [(builtin equalsInteger)
                                                                    siv_ctag_23
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    siv_cpair_22]])
                                                                    [(builtin unConstrData)
                                                                    siv_cred_21]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_aflds_20]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_84]])
                                                                    [(builtin unConstrData)
                                                                    siv_addr_19]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_toflds_18]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_88]])
                                                                    [(builtin unConstrData)
                                                                    siv_txout_17]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_91]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    siv_iflds_16]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_94]])
                                                                    [(builtin unConstrData)
                                                                    siv_head_15]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    siv_lst_9]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    siv_lst_9]])))]])
                                                                    [(builtin unListData)
                                                                    siv_ins_d_5]])
                                                                  [(force
                                                                    (builtin headList))
                                                                    txfields_99]])
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 pair_101]])
                                                            [(builtin unConstrData)
                                                              POOL_CONTEXT]])
                                                         [(builtin bData)
                                                           (con bytestring #5441)]])
                                                      [(builtin bData)
                                                        (con bytestring #41414141414141414141414141414141414141414141414141414141)]]])
                                                 [(builtin bData)
                                                   (con bytestring #fefefefefefefefefefefefefefefefefefefefefefefefefefefefe)]])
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