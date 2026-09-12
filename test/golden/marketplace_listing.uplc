(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_21144
     [(lam v3_ctx_tag_21145
        [(lam v3_shape_tag_equal_542_21146
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_542_21146
               (delay
                 [(lam v3_ctx_fields_21147
                    [(lam v3_shape_tail_531_21148
                       [(lam LISTING_TRANSACTION_21149
                          [(lam v3_shape_tail_532_21150
                             [(lam LISTING_REDEEMER_21151
                                [(lam v3_shape_tail_533_21152
                                   [(lam SCRIPT_INFO_21153
                                      [(lam v3_shape_is_null_534_21154
                                         (force
                                           [(force (builtin ifThenElse))
                                             v3_shape_is_null_534_21154
                                             (delay
                                               [(lam v3_txinfo_pair_21155
                                                  [(lam v3_txinfo_tag_21156
                                                     [(lam v3_shape_tag_equal_526_21157
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            v3_shape_tag_equal_526_21157
                                                            (delay
                                                              [(lam v3_txinfo_fields_21158
                                                                 [(lam v3_shape_tail_492_21159
                                                                    [(lam v3_shape_tail_493_21160
                                                                    [(lam v3_shape_tail_494_21161
                                                                    [(lam v3_shape_tail_495_21162
                                                                    [(lam v3_shape_tail_496_21163
                                                                    [(lam v3_shape_tail_497_21164
                                                                    [(lam v3_shape_tail_498_21165
                                                                    [(lam v3_shape_tail_499_21166
                                                                    [(lam v3_shape_tail_500_21167
                                                                    [(lam v3_shape_tail_501_21168
                                                                    [(lam v3_shape_tail_502_21169
                                                                    [(lam v3_shape_tail_503_21170
                                                                    [(lam v3_shape_tail_504_21171
                                                                    [(lam v3_shape_tail_505_21172
                                                                    [(lam v3_shape_tail_506_21173
                                                                    [(lam v3_shape_tail_507_21174
                                                                    [(lam v3_shape_is_null_508_21175
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_508_21175
                                                                    (delay
                                                                    [(lam v3_si_pair_21176
                                                                    [(lam v3_si_tag_21177
                                                                    [(lam v3_shape_tag_equal_487_21178
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_487_21178
                                                                    (delay
                                                                    [(lam v3_si_fields_21179
                                                                    [(lam v3_shape_tail_479_21180
                                                                    [(lam v3_shape_tail_480_21182
                                                                    [(lam v3_maybeDatum_21183
                                                                    [(lam v3_shape_is_null_481_21184
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_481_21184
                                                                    (delay
                                                                    [(lam v3_md_pair_21185
                                                                    [(lam v3_md_tag_21186
                                                                    [(lam v3_shape_tag_equal_474_21187
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_474_21187
                                                                    (delay
                                                                    [(lam v3_md_fields_21188
                                                                    [(lam v3_shape_tail_469_21189
                                                                    [(lam LISTING_DATUM_21190
                                                                    [(lam v3_shape_is_null_470_21191
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_470_21191
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_var_465_21501
                                                                    [(lam cc_unwrapped_466_21502
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_466_21502
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    cc_var_465_21501]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER_21151]]]]
                                                                    (delay
                                                                    [(lam link_fields_cached_listing_datum_26_21219
                                                                    [(lam WS_PRICE_CACHE_uw_35_21222
                                                                    [(lam WS_ROY_BPS_CACHE_uw_49_21229
                                                                    [(lam WS_MKT_BPS_CACHE_uw_65_21237
                                                                    [(lam WS_ROYALTY_AMT_21241
                                                                    [(lam WS_MARKET_AMT_21245
                                                                    [(lam WS_SELLER_AMT_21249
                                                                    [(lam WS_PAID_CHECK_21328
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID_CHECK_21328
                                                                    WS_SELLER_AMT_21249]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAID_CHECK_21411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID_CHECK_21411
                                                                    WS_ROYALTY_AMT_21241]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PAID_CHECK_21497
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_PAID_CHECK_21497
                                                                    WS_MARKET_AMT_21245]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_pkh_b_366_21420
                                                                    [(lam vpp_policy_b_367_21424
                                                                    [(lam vpp_name_b_368_21429
                                                                    [(lam pair_451_21430
                                                                    [(lam txfields_445_21431
                                                                    [(lam tl_446_21432
                                                                    [(lam tl_447_21433
                                                                    [(lam vpp_outs_d_359_21434
                                                                    [(lam vpp_outs_l_360_21435
                                                                    [(lam vpp_walker_361_21496
                                                                    [vpp_walker_361_21496
                                                                    vpp_outs_l_360_21435
                                                                    (con integer 0)])
                                                                    [(lam f_21491
                                                                    [(lam x_21494
                                                                    [f_21491
                                                                    (lam v_21495
                                                                    [x_21494
                                                                    x_21494
                                                                    v_21495])])
                                                                    (lam x_21492
                                                                    [f_21491
                                                                    (lam v_21493
                                                                    [x_21492
                                                                    x_21492
                                                                    v_21493])])])
                                                                    (lam vpp_self_362_21436
                                                                    (lam vpp_lst_363_21437
                                                                    (lam vpp_acc_364_21438
                                                                    [(lam vpp_empty_383_21439
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_383_21439
                                                                    (delay
                                                                    vpp_acc_364_21438)
                                                                    (delay
                                                                    [(lam vpp_head_369_21440
                                                                    [(lam pair_440_21441
                                                                    [(lam vpp_oflds_370_21442
                                                                    [(lam vpp_addr_371_21443
                                                                    [(lam pair_436_21444
                                                                    [(lam vpp_aflds_372_21445
                                                                    [(lam vpp_cred_373_21446
                                                                    [(lam vpp_cpair_374_21447
                                                                    [(lam vpp_ctag_375_21448
                                                                    [(lam vpp_ispk_384_21449
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_384_21449
                                                                    (delay
                                                                    [(lam vpp_cflds_376_21451
                                                                    [(lam vpp_apkh_377_21452
                                                                    [(lam vpp_match_385_21453
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_385_21453
                                                                    (delay
                                                                    [(lam tl_426_21455
                                                                    [(lam vpp_val_378_21456
                                                                    [(lam vpp_outer_379_21457
                                                                    [(lam vpp_amt_380_21488
                                                                    [(lam vpp_acc1_381_21489
                                                                    [(lam vpp_tail_382_21490
                                                                    [vpp_self_362_21436
                                                                    vpp_tail_382_21490
                                                                    vpp_acc1_381_21489])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_363_21437]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_364_21438
                                                                    vpp_amt_380_21488]])
                                                                    [(lam lookup_fn_412_21487
                                                                    [lookup_fn_412_21487
                                                                    vpp_outer_379_21457])
                                                                    [(lam f_21482
                                                                    [(lam x_21485
                                                                    [f_21482
                                                                    (lam v_21486
                                                                    [x_21485
                                                                    x_21485
                                                                    v_21486])])
                                                                    (lam x_21483
                                                                    [f_21482
                                                                    (lam v_21484
                                                                    [x_21483
                                                                    x_21483
                                                                    v_21484])])])
                                                                    (lam lookup_self_21458
                                                                    (lam lookup_lst_413_21459
                                                                    [(lam lookup_empty_414_21460
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_414_21460
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_415_21461
                                                                    [(lam lookup_key_416_21462
                                                                    [(lam lookup_match_417_21463
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_417_21463
                                                                    (delay
                                                                    [(lam voa_inner_m_393_21465
                                                                    [(lam voa_inner_p_394_21466
                                                                    [(lam lookup_fn_398_21481
                                                                    [lookup_fn_398_21481
                                                                    voa_inner_p_394_21466])
                                                                    [(lam f_21476
                                                                    [(lam x_21479
                                                                    [f_21476
                                                                    (lam v_21480
                                                                    [x_21479
                                                                    x_21479
                                                                    v_21480])])
                                                                    (lam x_21477
                                                                    [f_21476
                                                                    (lam v_21478
                                                                    [x_21477
                                                                    x_21477
                                                                    v_21478])])])
                                                                    (lam lookup_self_21467
                                                                    (lam lookup_lst_399_21468
                                                                    [(lam lookup_empty_400_21469
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_400_21469
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_401_21470
                                                                    [(lam lookup_key_402_21471
                                                                    [(lam lookup_match_403_21472
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_403_21472
                                                                    (delay
                                                                    [(lam voa_amount_d_395_21474
                                                                    [(builtin unIData)
                                                                    voa_amount_d_395_21474])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_401_21470]])
                                                                    (delay
                                                                    [(lam lookup_tail_404_21473
                                                                    [lookup_self_21467
                                                                    lookup_tail_404_21473])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_399_21468]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_402_21471
                                                                    vpp_name_b_368_21429]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_401_21470]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_399_21468]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_399_21468]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_393_21465]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_415_21461]])
                                                                    (delay
                                                                    [(lam lookup_tail_418_21464
                                                                    [lookup_self_21458
                                                                    lookup_tail_418_21464])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_413_21459]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_416_21462
                                                                    vpp_policy_b_367_21424]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_415_21461]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_413_21459]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_413_21459]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_378_21456]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_426_21455]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_370_21442]])
                                                                    (delay
                                                                    [(lam vpp_tail_382_21454
                                                                    [vpp_self_362_21436
                                                                    vpp_tail_382_21454
                                                                    vpp_acc_364_21438])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_363_21437]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_377_21452
                                                                    vpp_pkh_b_366_21420]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_376_21451]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_374_21447]])
                                                                    (delay
                                                                    [(lam vpp_tail_382_21450
                                                                    [vpp_self_362_21436
                                                                    vpp_tail_382_21450
                                                                    vpp_acc_364_21438])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_363_21437]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_375_21448
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_374_21447]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_373_21446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_372_21445]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_436_21444]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_371_21443]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_370_21442]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_440_21441]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_369_21440]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_363_21437]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_363_21437]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_359_21434]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_447_21433]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_446_21432]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_445_21431]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_451_21430]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_TRANSACTION_21149]])
                                                                    [(lam link_record_tail_351_21425
                                                                    [(lam link_record_tail_352_21426
                                                                    [(lam link_record_tail_353_21427
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_353_21427])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_352_21426]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_351_21425]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]])
                                                                    [(lam link_record_tail_345_21421
                                                                    [(lam link_record_tail_346_21422
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_346_21422])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_345_21421]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]])
                                                                    [(lam link_record_tail_329_21412
                                                                    [(lam link_record_tail_330_21413
                                                                    [(lam link_record_tail_331_21414
                                                                    [(lam link_record_tail_332_21415
                                                                    [(lam link_record_tail_333_21416
                                                                    [(lam link_record_tail_334_21417
                                                                    [(lam link_record_tail_335_21418
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_335_21418])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_334_21417]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_333_21416]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_332_21415]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_331_21414]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_330_21413]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_329_21412]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]]])]))
                                                                    [(lam vpp_pkh_b_237_21334
                                                                    [(lam vpp_policy_b_238_21338
                                                                    [(lam vpp_name_b_239_21343
                                                                    [(lam pair_322_21344
                                                                    [(lam txfields_316_21345
                                                                    [(lam tl_317_21346
                                                                    [(lam tl_318_21347
                                                                    [(lam vpp_outs_d_230_21348
                                                                    [(lam vpp_outs_l_231_21349
                                                                    [(lam vpp_walker_232_21410
                                                                    [vpp_walker_232_21410
                                                                    vpp_outs_l_231_21349
                                                                    (con integer 0)])
                                                                    [(lam f_21405
                                                                    [(lam x_21408
                                                                    [f_21405
                                                                    (lam v_21409
                                                                    [x_21408
                                                                    x_21408
                                                                    v_21409])])
                                                                    (lam x_21406
                                                                    [f_21405
                                                                    (lam v_21407
                                                                    [x_21406
                                                                    x_21406
                                                                    v_21407])])])
                                                                    (lam vpp_self_233_21350
                                                                    (lam vpp_lst_234_21351
                                                                    (lam vpp_acc_235_21352
                                                                    [(lam vpp_empty_254_21353
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_254_21353
                                                                    (delay
                                                                    vpp_acc_235_21352)
                                                                    (delay
                                                                    [(lam vpp_head_240_21354
                                                                    [(lam pair_311_21355
                                                                    [(lam vpp_oflds_241_21356
                                                                    [(lam vpp_addr_242_21357
                                                                    [(lam pair_307_21358
                                                                    [(lam vpp_aflds_243_21359
                                                                    [(lam vpp_cred_244_21360
                                                                    [(lam vpp_cpair_245_21361
                                                                    [(lam vpp_ctag_246_21362
                                                                    [(lam vpp_ispk_255_21363
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_255_21363
                                                                    (delay
                                                                    [(lam vpp_cflds_247_21365
                                                                    [(lam vpp_apkh_248_21366
                                                                    [(lam vpp_match_256_21367
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_256_21367
                                                                    (delay
                                                                    [(lam tl_297_21369
                                                                    [(lam vpp_val_249_21370
                                                                    [(lam vpp_outer_250_21371
                                                                    [(lam vpp_amt_251_21402
                                                                    [(lam vpp_acc1_252_21403
                                                                    [(lam vpp_tail_253_21404
                                                                    [vpp_self_233_21350
                                                                    vpp_tail_253_21404
                                                                    vpp_acc1_252_21403])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_234_21351]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_235_21352
                                                                    vpp_amt_251_21402]])
                                                                    [(lam lookup_fn_283_21401
                                                                    [lookup_fn_283_21401
                                                                    vpp_outer_250_21371])
                                                                    [(lam f_21396
                                                                    [(lam x_21399
                                                                    [f_21396
                                                                    (lam v_21400
                                                                    [x_21399
                                                                    x_21399
                                                                    v_21400])])
                                                                    (lam x_21397
                                                                    [f_21396
                                                                    (lam v_21398
                                                                    [x_21397
                                                                    x_21397
                                                                    v_21398])])])
                                                                    (lam lookup_self_21372
                                                                    (lam lookup_lst_284_21373
                                                                    [(lam lookup_empty_285_21374
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_285_21374
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_286_21375
                                                                    [(lam lookup_key_287_21376
                                                                    [(lam lookup_match_288_21377
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_288_21377
                                                                    (delay
                                                                    [(lam voa_inner_m_264_21379
                                                                    [(lam voa_inner_p_265_21380
                                                                    [(lam lookup_fn_269_21395
                                                                    [lookup_fn_269_21395
                                                                    voa_inner_p_265_21380])
                                                                    [(lam f_21390
                                                                    [(lam x_21393
                                                                    [f_21390
                                                                    (lam v_21394
                                                                    [x_21393
                                                                    x_21393
                                                                    v_21394])])
                                                                    (lam x_21391
                                                                    [f_21390
                                                                    (lam v_21392
                                                                    [x_21391
                                                                    x_21391
                                                                    v_21392])])])
                                                                    (lam lookup_self_21381
                                                                    (lam lookup_lst_270_21382
                                                                    [(lam lookup_empty_271_21383
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_271_21383
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_272_21384
                                                                    [(lam lookup_key_273_21385
                                                                    [(lam lookup_match_274_21386
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_274_21386
                                                                    (delay
                                                                    [(lam voa_amount_d_266_21388
                                                                    [(builtin unIData)
                                                                    voa_amount_d_266_21388])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_272_21384]])
                                                                    (delay
                                                                    [(lam lookup_tail_275_21387
                                                                    [lookup_self_21381
                                                                    lookup_tail_275_21387])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_270_21382]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_273_21385
                                                                    vpp_name_b_239_21343]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_272_21384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_270_21382]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_270_21382]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_264_21379]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_286_21375]])
                                                                    (delay
                                                                    [(lam lookup_tail_289_21378
                                                                    [lookup_self_21372
                                                                    lookup_tail_289_21378])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_284_21373]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_287_21376
                                                                    vpp_policy_b_238_21338]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_286_21375]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_284_21373]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_284_21373]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_249_21370]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_297_21369]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_241_21356]])
                                                                    (delay
                                                                    [(lam vpp_tail_253_21368
                                                                    [vpp_self_233_21350
                                                                    vpp_tail_253_21368
                                                                    vpp_acc_235_21352])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_234_21351]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_248_21366
                                                                    vpp_pkh_b_237_21334]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_247_21365]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_245_21361]])
                                                                    (delay
                                                                    [(lam vpp_tail_253_21364
                                                                    [vpp_self_233_21350
                                                                    vpp_tail_253_21364
                                                                    vpp_acc_235_21352])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_234_21351]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_246_21362
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_245_21361]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_244_21360]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_243_21359]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_307_21358]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_242_21357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_241_21356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_311_21355]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_240_21354]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_234_21351]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_234_21351]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_230_21348]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_318_21347]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_317_21346]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_316_21345]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_322_21344]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_TRANSACTION_21149]])
                                                                    [(lam link_record_tail_222_21339
                                                                    [(lam link_record_tail_223_21340
                                                                    [(lam link_record_tail_224_21341
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_224_21341])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_223_21340]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_222_21339]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]])
                                                                    [(lam link_record_tail_216_21335
                                                                    [(lam link_record_tail_217_21336
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_217_21336])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_216_21335]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]])
                                                                    [(lam link_record_tail_206_21329
                                                                    [(lam link_record_tail_207_21330
                                                                    [(lam link_record_tail_208_21331
                                                                    [(lam link_record_tail_209_21332
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_209_21332])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_208_21331]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_207_21330]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_206_21329]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]]])]))
                                                                    [(lam vpp_pkh_b_114_21251
                                                                    [(lam vpp_policy_b_115_21255
                                                                    [(lam vpp_name_b_116_21260
                                                                    [(lam pair_199_21261
                                                                    [(lam txfields_193_21262
                                                                    [(lam tl_194_21263
                                                                    [(lam tl_195_21264
                                                                    [(lam vpp_outs_d_107_21265
                                                                    [(lam vpp_outs_l_108_21266
                                                                    [(lam vpp_walker_109_21327
                                                                    [vpp_walker_109_21327
                                                                    vpp_outs_l_108_21266
                                                                    (con integer 0)])
                                                                    [(lam f_21322
                                                                    [(lam x_21325
                                                                    [f_21322
                                                                    (lam v_21326
                                                                    [x_21325
                                                                    x_21325
                                                                    v_21326])])
                                                                    (lam x_21323
                                                                    [f_21322
                                                                    (lam v_21324
                                                                    [x_21323
                                                                    x_21323
                                                                    v_21324])])])
                                                                    (lam vpp_self_110_21267
                                                                    (lam vpp_lst_111_21268
                                                                    (lam vpp_acc_112_21269
                                                                    [(lam vpp_empty_131_21270
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_131_21270
                                                                    (delay
                                                                    vpp_acc_112_21269)
                                                                    (delay
                                                                    [(lam vpp_head_117_21271
                                                                    [(lam pair_188_21272
                                                                    [(lam vpp_oflds_118_21273
                                                                    [(lam vpp_addr_119_21274
                                                                    [(lam pair_184_21275
                                                                    [(lam vpp_aflds_120_21276
                                                                    [(lam vpp_cred_121_21277
                                                                    [(lam vpp_cpair_122_21278
                                                                    [(lam vpp_ctag_123_21279
                                                                    [(lam vpp_ispk_132_21280
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_132_21280
                                                                    (delay
                                                                    [(lam vpp_cflds_124_21282
                                                                    [(lam vpp_apkh_125_21283
                                                                    [(lam vpp_match_133_21284
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_133_21284
                                                                    (delay
                                                                    [(lam tl_174_21286
                                                                    [(lam vpp_val_126_21287
                                                                    [(lam vpp_outer_127_21288
                                                                    [(lam vpp_amt_128_21319
                                                                    [(lam vpp_acc1_129_21320
                                                                    [(lam vpp_tail_130_21321
                                                                    [vpp_self_110_21267
                                                                    vpp_tail_130_21321
                                                                    vpp_acc1_129_21320])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_111_21268]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_112_21269
                                                                    vpp_amt_128_21319]])
                                                                    [(lam lookup_fn_160_21318
                                                                    [lookup_fn_160_21318
                                                                    vpp_outer_127_21288])
                                                                    [(lam f_21313
                                                                    [(lam x_21316
                                                                    [f_21313
                                                                    (lam v_21317
                                                                    [x_21316
                                                                    x_21316
                                                                    v_21317])])
                                                                    (lam x_21314
                                                                    [f_21313
                                                                    (lam v_21315
                                                                    [x_21314
                                                                    x_21314
                                                                    v_21315])])])
                                                                    (lam lookup_self_21289
                                                                    (lam lookup_lst_161_21290
                                                                    [(lam lookup_empty_162_21291
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_162_21291
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_163_21292
                                                                    [(lam lookup_key_164_21293
                                                                    [(lam lookup_match_165_21294
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_165_21294
                                                                    (delay
                                                                    [(lam voa_inner_m_141_21296
                                                                    [(lam voa_inner_p_142_21297
                                                                    [(lam lookup_fn_146_21312
                                                                    [lookup_fn_146_21312
                                                                    voa_inner_p_142_21297])
                                                                    [(lam f_21307
                                                                    [(lam x_21310
                                                                    [f_21307
                                                                    (lam v_21311
                                                                    [x_21310
                                                                    x_21310
                                                                    v_21311])])
                                                                    (lam x_21308
                                                                    [f_21307
                                                                    (lam v_21309
                                                                    [x_21308
                                                                    x_21308
                                                                    v_21309])])])
                                                                    (lam lookup_self_21298
                                                                    (lam lookup_lst_147_21299
                                                                    [(lam lookup_empty_148_21300
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_148_21300
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_149_21301
                                                                    [(lam lookup_key_150_21302
                                                                    [(lam lookup_match_151_21303
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_151_21303
                                                                    (delay
                                                                    [(lam voa_amount_d_143_21305
                                                                    [(builtin unIData)
                                                                    voa_amount_d_143_21305])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_149_21301]])
                                                                    (delay
                                                                    [(lam lookup_tail_152_21304
                                                                    [lookup_self_21298
                                                                    lookup_tail_152_21304])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_147_21299]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_150_21302
                                                                    vpp_name_b_116_21260]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_149_21301]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_147_21299]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_147_21299]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_141_21296]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_163_21292]])
                                                                    (delay
                                                                    [(lam lookup_tail_166_21295
                                                                    [lookup_self_21289
                                                                    lookup_tail_166_21295])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_161_21290]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_164_21293
                                                                    vpp_policy_b_115_21255]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_163_21292]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_161_21290]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_161_21290]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_126_21287]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_174_21286]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_118_21273]])
                                                                    (delay
                                                                    [(lam vpp_tail_130_21285
                                                                    [vpp_self_110_21267
                                                                    vpp_tail_130_21285
                                                                    vpp_acc_112_21269])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_111_21268]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_125_21283
                                                                    vpp_pkh_b_114_21251]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_124_21282]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_122_21278]])
                                                                    (delay
                                                                    [(lam vpp_tail_130_21281
                                                                    [vpp_self_110_21267
                                                                    vpp_tail_130_21281
                                                                    vpp_acc_112_21269])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_111_21268]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_123_21279
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_122_21278]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_121_21277]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_120_21276]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_184_21275]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_119_21274]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_118_21273]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_188_21272]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_117_21271]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_111_21268]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_111_21268]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_107_21265]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_195_21264]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_194_21263]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_193_21262]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_199_21261]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_TRANSACTION_21149]])
                                                                    [(lam link_record_tail_99_21256
                                                                    [(lam link_record_tail_100_21257
                                                                    [(lam link_record_tail_101_21258
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_101_21258])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_100_21257]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_99_21256]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]])
                                                                    [(lam link_record_tail_93_21252
                                                                    [(lam link_record_tail_94_21253
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_94_21253])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_93_21252]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_fields_cached_listing_datum_26_21219]]])
                                                                    [(lam x_84_21247
                                                                    [(builtin subtractInteger)
                                                                    x_84_21247
                                                                    WS_MARKET_AMT_21245])
                                                                    [(builtin subtractInteger)
                                                                    WS_PRICE_CACHE_uw_35_21222
                                                                    WS_ROYALTY_AMT_21241]]])
                                                                    [(lam x_76_21243
                                                                    [(builtin divideInteger)
                                                                    x_76_21243
                                                                    (con integer 10000)])
                                                                    [(builtin multiplyInteger)
                                                                    WS_PRICE_CACHE_uw_35_21222
                                                                    WS_MKT_BPS_CACHE_uw_65_21237]]])
                                                                    [(lam x_68_21239
                                                                    [(builtin divideInteger)
                                                                    x_68_21239
                                                                    (con integer 10000)])
                                                                    [(builtin multiplyInteger)
                                                                    WS_PRICE_CACHE_uw_35_21222
                                                                    WS_ROY_BPS_CACHE_uw_49_21229]]])
                                                                    [(builtin unIData)
                                                                    [(lam link_record_tail_51_21230
                                                                    [(lam link_record_tail_52_21231
                                                                    [(lam link_record_tail_53_21232
                                                                    [(lam link_record_tail_54_21233
                                                                    [(lam link_record_tail_55_21234
                                                                    [(lam link_record_tail_56_21235
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_56_21235])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_55_21234]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_54_21233]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_53_21232]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_52_21231]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_51_21230]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]]])
                                                                    [(builtin unIData)
                                                                    [(lam link_record_tail_37_21223
                                                                    [(lam link_record_tail_38_21224
                                                                    [(lam link_record_tail_39_21225
                                                                    [(lam link_record_tail_40_21226
                                                                    [(lam link_record_tail_41_21227
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_41_21227])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_40_21226]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_39_21225]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_38_21224]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_37_21223]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]]])
                                                                    [(builtin unIData)
                                                                    [(lam link_record_tail_31_21220
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_31_21220])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_listing_datum_26_21219]]]])
                                                                    [(lam link_record_pair_27_21217
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    link_record_pair_27_21217])
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM_21190]]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_var_460_21214
                                                                    [(lam cc_unwrapped_461_21215
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_461_21215
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    cc_var_460_21214]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER_21151]]]]
                                                                    (delay
                                                                    [(lam sig_expected_3_21192
                                                                    [(lam pair_23_21193
                                                                    [(lam txfields_5_21194
                                                                    [(lam tl_6_21195
                                                                    [(lam tl_7_21196
                                                                    [(lam tl_8_21197
                                                                    [(lam tl_9_21198
                                                                    [(lam tl_10_21199
                                                                    [(lam tl_11_21200
                                                                    [(lam tl_12_21201
                                                                    [(lam tl_13_21202
                                                                    [(lam sig_data_21203
                                                                    [(lam sig_list_21204
                                                                    [(lam sig_present_2_21213
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sig_present_2_21213
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(lam f_21208
                                                                    [(lam x_21211
                                                                    [f_21208
                                                                    (lam v_21212
                                                                    [x_21211
                                                                    x_21211
                                                                    v_21212])])
                                                                    (lam x_21209
                                                                    [f_21208
                                                                    (lam v_21210
                                                                    [x_21209
                                                                    x_21209
                                                                    v_21210])])])
                                                                    (lam contains_rec_21205
                                                                    (lam elem_21206
                                                                    (lam lst_21207
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_21207]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsData)
                                                                    elem_21206
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_21207]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_21205
                                                                    elem_21206
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_21207]])]))]))))
                                                                    sig_expected_3_21192
                                                                    sig_list_21204]])
                                                                    [(builtin unListData)
                                                                    sig_data_21203]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_13_21202]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_12_21201]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_11_21200]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_10_21199]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_9_21198]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_8_21197]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_7_21196]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_6_21195]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_5_21194]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_23_21193]])
                                                                    [(builtin unConstrData)
                                                                    LISTING_TRANSACTION_21149]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM_21190]]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_469_21189]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_md_fields_21188]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_21188]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_21185]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_21186
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_21185]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_21183]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_480_21182]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_479_21180]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_479_21180]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_21179]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_21176]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_21177
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_21176]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_21153]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_507_21174]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_506_21173]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_505_21172]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_504_21171]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_503_21170]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_502_21169]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_501_21168]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_500_21167]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_499_21166]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_498_21165]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_497_21164]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_496_21163]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_495_21162]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_494_21161]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_493_21160]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_492_21159]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_txinfo_fields_21158]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  v3_txinfo_pair_21155]])
                                                            (delay (error))]))
                                                       [(builtin equalsInteger)
                                                         v3_txinfo_tag_21156
                                                         (con integer 0)]])
                                                    [(force
                                                       (force
                                                         (builtin fstPair)))
                                                      v3_txinfo_pair_21155]])
                                                 [(builtin unConstrData)
                                                   LISTING_TRANSACTION_21149]])
                                             (delay (error))]))
                                        [(force (builtin nullList))
                                          v3_shape_tail_533_21152]])
                                     [(force (builtin headList))
                                       v3_shape_tail_532_21150]])
                                  [(force (builtin tailList))
                                    v3_shape_tail_532_21150]])
                               [(force (builtin headList))
                                 v3_shape_tail_531_21148]])
                            [(force (builtin tailList))
                              v3_shape_tail_531_21148]])
                         [(force (builtin headList)) v3_ctx_fields_21147]])
                      [(force (builtin tailList)) v3_ctx_fields_21147]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_21144]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_21145 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_21144]])
    [(builtin unConstrData) ctx_0]]))