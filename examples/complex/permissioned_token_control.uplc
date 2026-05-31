(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam CONTROL_CONTEXT
           [(lam v3_ctx_tail1
              [(lam CONTROL_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam CONTROL_DATUM
                                            [(lam CONTROL_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_336
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_336
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             CONTROL_REDEEMER]]]]]
                                                   (delay
                                                     [(lam ignore_72
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_37
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_37
                                                                 (con integer 1)])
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
                                                                    CONTROL_DATUM]]]]]]]]]
                                                            (delay (error))
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam x_39_int_43
                                                                    [(lam gt_result_44
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_44
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_39_int_43]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_46_int_50
                                                                    [(lam y_47_int_51
                                                                    [(builtin lessThanInteger)
                                                                    y_47_int_51
                                                                    x_46_int_50])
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
                                                                    CONTROL_DATUM]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_ISSUER_PKH_uw_54
                                                                    [(lam WS_NEW_MASTER_PKH_uw_56
                                                                    [(lam WS_NEW_MINTER_PKH_uw_58
                                                                    [(lam WS_NEW_MINTER_QUOTA
                                                                    [(lam WS_NEW_PAUSED_uw_68
                                                                    [(lam WS_EXPECTED_MINT_uw_70
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_396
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
                                                                    [(lam pair_434
                                                                    [(lam txfields_428
                                                                    [(lam tl_429
                                                                    [(lam tl_430
                                                                    [(lam ash_outs_d_398
                                                                    [(lam ash_outs_l_399
                                                                    [(lam ash_out_400
                                                                    [(lam pair_423
                                                                    [(lam ash_out_fields_401
                                                                    [(lam ash_addr_402
                                                                    [(lam ash_addr_pair_403
                                                                    [(lam ash_addr_fields_404
                                                                    [(lam ash_pc_405
                                                                    [(lam ash_pc_pair_406
                                                                    [(lam ash_pc_tag_407
                                                                    [(lam ash_is_script_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_410
                                                                    (delay
                                                                    [(lam ash_pc_fields_408
                                                                    [(lam ash_hash_409
                                                                    [(lam ash_hash_eq_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_411
                                                                    (delay
                                                                    [(lam adatum_f_451
                                                                    [(lam adatum_f_452
                                                                    [(lam adatum_f_453
                                                                    [(lam adatum_f_454
                                                                    [(lam adatum_f_455
                                                                    [(lam adatum_nil_445
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_l_461
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_exp_448
                                                                    [(lam pair_484
                                                                    [(lam txfields_478
                                                                    [(lam tl_479
                                                                    [(lam tl_480
                                                                    [(lam outputs_d_437
                                                                    [(lam outputs_l_438
                                                                    [(lam txout_439
                                                                    [(lam pair_473
                                                                    [(lam outfields_440
                                                                    [(lam tl_468
                                                                    [(lam tl_469
                                                                    [(lam outdatum_441
                                                                    [(lam dpair_442
                                                                    [(lam dfields_443
                                                                    [(lam adatum_444
                                                                    [(lam eq_449
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_449
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_554
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_EXPECTED_MINT_uw_70]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_517
                                                                    [(lam lookup_fn_537
                                                                    [lookup_fn_537
                                                                    voa_outer_p_517])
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
                                                                    (lam lookup_lst_538
                                                                    [(lam lookup_empty_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_539
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_540
                                                                    [(lam lookup_key_541
                                                                    [(lam lookup_match_542
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_542
                                                                    (delay
                                                                    [(lam voa_inner_m_518
                                                                    [(lam voa_inner_p_519
                                                                    [(lam lookup_fn_523
                                                                    [lookup_fn_523
                                                                    voa_inner_p_519])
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
                                                                    (lam lookup_lst_524
                                                                    [(lam lookup_empty_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_525
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_526
                                                                    [(lam lookup_key_527
                                                                    [(lam lookup_match_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_528
                                                                    (delay
                                                                    [(lam voa_amount_d_520
                                                                    [(builtin unIData)
                                                                    voa_amount_d_520])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_526]])
                                                                    (delay
                                                                    [(lam lookup_tail_529
                                                                    [lookup_self
                                                                    lookup_tail_529])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_524]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_527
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
                                                                    CONTROL_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_526]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_524]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_524]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_540]])
                                                                    (delay
                                                                    [(lam lookup_tail_543
                                                                    [lookup_self
                                                                    lookup_tail_543])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_538]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_541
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
                                                                    CONTROL_DATUM]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_540]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_538]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_538]]))]])
                                                                    [(lam pair_514
                                                                    [(lam txfields_504
                                                                    [(lam tl_505
                                                                    [(lam tl_506
                                                                    [(lam tl_507
                                                                    [(lam tl_508
                                                                    [(lam vom_mint_d_501
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_501])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_507]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_506]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_505]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_504]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_514]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_444
                                                                    adatum_exp_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_443]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_442]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_469]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_473]])
                                                                    [(builtin unConstrData)
                                                                    txout_439]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_438]])
                                                                    [(builtin unListData)
                                                                    outputs_d_437]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_480]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_478]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_484]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_451
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_452
                                                                    adatum_l_462]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_453
                                                                    adatum_l_461]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_454
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_455
                                                                    adatum_l_459]])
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
                                                                    CONTROL_DATUM]]]]]]]]
                                                                    adatum_l_458]])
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
                                                                    CONTROL_DATUM]]]]]]]]]
                                                                    adatum_nil_445]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_PAUSED_uw_68]])
                                                                    [(builtin iData)
                                                                    WS_NEW_MINTER_QUOTA]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MINTER_PKH_uw_58]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MASTER_PKH_uw_56]])
                                                                    [(builtin bData)
                                                                    WS_NEW_ISSUER_PKH_uw_54]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_409
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_406]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_407
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_406]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_404]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_403]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_402]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_401]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_423]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_400]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_399]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_398]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_429]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_428]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])]))
                                                                    [(lam pair_389
                                                                    [(lam txfields_383
                                                                    [(lam tl_384
                                                                    [(lam tl_385
                                                                    [(lam cto_outs_d_338
                                                                    [(lam cto_outs_l_339
                                                                    [(lam cto_walker_340
                                                                    [cto_walker_340
                                                                    cto_outs_l_339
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
                                                                    (lam cto_self_341
                                                                    (lam cto_lst_342
                                                                    (lam cto_acc_343
                                                                    [(lam cto_empty_357
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_357
                                                                    (delay
                                                                    cto_acc_343)
                                                                    (delay
                                                                    [(lam cto_head_346
                                                                    [(lam pair_378
                                                                    [(lam cto_toflds_347
                                                                    [(lam cto_addr_348
                                                                    [(lam pair_374
                                                                    [(lam cto_aflds_349
                                                                    [(lam cto_cred_350
                                                                    [(lam cto_cpair_351
                                                                    [(lam cto_ctag_352
                                                                    [(lam cto_isscr_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_358
                                                                    (delay
                                                                    [(lam cto_cflds_353
                                                                    [(lam cto_hash_354
                                                                    [(lam cto_hashe_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_359
                                                                    (delay
                                                                    [(lam cto_acc1_355
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc1_355])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_343
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_354
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_353]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_351]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_352
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_351]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_350]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_349]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_374]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_348]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_378]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_346]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_342]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_342]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_384]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_389]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]])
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
                                                                    CONTROL_DATUM]]]]]]]]])
                                                                    [(lam x_61_int_64
                                                                    [(lam y_62_int_65
                                                                    [(builtin subtractInteger)
                                                                    x_61_int_64
                                                                    y_62_int_65])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]])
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
                                                                    CONTROL_DATUM]]]]]]]]])
                                                                    [(builtin unBData)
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
                                                                    CONTROL_DATUM]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])]))]))]))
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]]])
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
                                                           CONTROL_CONTEXT]]])
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_331
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_331
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   CONTROL_REDEEMER]]]]]
                                                         (delay
                                                           [(lam ignore_122
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam x_106_int_110
                                                                    [(builtin lessThanInteger)
                                                                    x_106_int_110
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam WS_NEW_ISSUER_PKH_uw_112
                                                                    [(lam WS_NEW_MASTER_PKH_uw_114
                                                                    [(lam WS_NEW_MINTER_PKH_uw_116
                                                                    [(lam WS_NEW_MINTER_QUOTA_uw_118
                                                                    [(lam WS_NEW_PAUSED_uw_120
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_396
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
                                                                    [(lam pair_434
                                                                    [(lam txfields_428
                                                                    [(lam tl_429
                                                                    [(lam tl_430
                                                                    [(lam ash_outs_d_398
                                                                    [(lam ash_outs_l_399
                                                                    [(lam ash_out_400
                                                                    [(lam pair_423
                                                                    [(lam ash_out_fields_401
                                                                    [(lam ash_addr_402
                                                                    [(lam ash_addr_pair_403
                                                                    [(lam ash_addr_fields_404
                                                                    [(lam ash_pc_405
                                                                    [(lam ash_pc_pair_406
                                                                    [(lam ash_pc_tag_407
                                                                    [(lam ash_is_script_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_410
                                                                    (delay
                                                                    [(lam ash_pc_fields_408
                                                                    [(lam ash_hash_409
                                                                    [(lam ash_hash_eq_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_411
                                                                    (delay
                                                                    [(lam adatum_f_451
                                                                    [(lam adatum_f_452
                                                                    [(lam adatum_f_453
                                                                    [(lam adatum_f_454
                                                                    [(lam adatum_f_455
                                                                    [(lam adatum_nil_445
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_l_461
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_exp_448
                                                                    [(lam pair_484
                                                                    [(lam txfields_478
                                                                    [(lam tl_479
                                                                    [(lam tl_480
                                                                    [(lam outputs_d_437
                                                                    [(lam outputs_l_438
                                                                    [(lam txout_439
                                                                    [(lam pair_473
                                                                    [(lam outfields_440
                                                                    [(lam tl_468
                                                                    [(lam tl_469
                                                                    [(lam outdatum_441
                                                                    [(lam dpair_442
                                                                    [(lam dfields_443
                                                                    [(lam adatum_444
                                                                    [(lam eq_449
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_449
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_554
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
                                                                    [(lam voa_outer_p_517
                                                                    [(lam lookup_fn_537
                                                                    [lookup_fn_537
                                                                    voa_outer_p_517])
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
                                                                    (lam lookup_lst_538
                                                                    [(lam lookup_empty_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_539
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_540
                                                                    [(lam lookup_key_541
                                                                    [(lam lookup_match_542
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_542
                                                                    (delay
                                                                    [(lam voa_inner_m_518
                                                                    [(lam voa_inner_p_519
                                                                    [(lam lookup_fn_523
                                                                    [lookup_fn_523
                                                                    voa_inner_p_519])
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
                                                                    (lam lookup_lst_524
                                                                    [(lam lookup_empty_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_525
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_526
                                                                    [(lam lookup_key_527
                                                                    [(lam lookup_match_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_528
                                                                    (delay
                                                                    [(lam voa_amount_d_520
                                                                    [(builtin unIData)
                                                                    voa_amount_d_520])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_526]])
                                                                    (delay
                                                                    [(lam lookup_tail_529
                                                                    [lookup_self
                                                                    lookup_tail_529])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_524]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_527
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
                                                                    CONTROL_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_526]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_524]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_524]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_540]])
                                                                    (delay
                                                                    [(lam lookup_tail_543
                                                                    [lookup_self
                                                                    lookup_tail_543])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_538]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_541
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
                                                                    CONTROL_DATUM]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_540]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_538]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_538]]))]])
                                                                    [(lam pair_514
                                                                    [(lam txfields_504
                                                                    [(lam tl_505
                                                                    [(lam tl_506
                                                                    [(lam tl_507
                                                                    [(lam tl_508
                                                                    [(lam vom_mint_d_501
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_501])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_507]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_506]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_505]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_504]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_514]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_444
                                                                    adatum_exp_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_443]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_442]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_469]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_473]])
                                                                    [(builtin unConstrData)
                                                                    txout_439]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_438]])
                                                                    [(builtin unListData)
                                                                    outputs_d_437]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_480]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_478]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_484]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_451
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_452
                                                                    adatum_l_462]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_453
                                                                    adatum_l_461]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_454
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_455
                                                                    adatum_l_459]])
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
                                                                    CONTROL_DATUM]]]]]]]]
                                                                    adatum_l_458]])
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
                                                                    CONTROL_DATUM]]]]]]]]]
                                                                    adatum_nil_445]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_PAUSED_uw_120]])
                                                                    [(builtin iData)
                                                                    WS_NEW_MINTER_QUOTA_uw_118]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MINTER_PKH_uw_116]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MASTER_PKH_uw_114]])
                                                                    [(builtin bData)
                                                                    WS_NEW_ISSUER_PKH_uw_112]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_409
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_406]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_407
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_406]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_404]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_403]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_402]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_401]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_423]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_400]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_399]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_398]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_429]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_428]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])]))
                                                                    [(lam pair_389
                                                                    [(lam txfields_383
                                                                    [(lam tl_384
                                                                    [(lam tl_385
                                                                    [(lam cto_outs_d_338
                                                                    [(lam cto_outs_l_339
                                                                    [(lam cto_walker_340
                                                                    [cto_walker_340
                                                                    cto_outs_l_339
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
                                                                    (lam cto_self_341
                                                                    (lam cto_lst_342
                                                                    (lam cto_acc_343
                                                                    [(lam cto_empty_357
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_357
                                                                    (delay
                                                                    cto_acc_343)
                                                                    (delay
                                                                    [(lam cto_head_346
                                                                    [(lam pair_378
                                                                    [(lam cto_toflds_347
                                                                    [(lam cto_addr_348
                                                                    [(lam pair_374
                                                                    [(lam cto_aflds_349
                                                                    [(lam cto_cred_350
                                                                    [(lam cto_cpair_351
                                                                    [(lam cto_ctag_352
                                                                    [(lam cto_isscr_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_358
                                                                    (delay
                                                                    [(lam cto_cflds_353
                                                                    [(lam cto_hash_354
                                                                    [(lam cto_hashe_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_359
                                                                    (delay
                                                                    [(lam cto_acc1_355
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc1_355])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_343
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_354
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_353]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_351]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_352
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_351]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_350]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_349]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_374]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_348]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_378]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_346]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_342]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_342]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_384]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_389]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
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
                                                                    CONTROL_DATUM]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]])
                                                                    [(builtin unBData)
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
                                                                    CONTROL_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])]))
                                                             [(lam pair_103
                                                                [(lam txfields_85
                                                                   [(lam tl_86
                                                                    [(lam tl_87
                                                                    [(lam tl_88
                                                                    [(lam tl_89
                                                                    [(lam tl_90
                                                                    [(lam tl_91
                                                                    [(lam tl_92
                                                                    [(lam tl_93
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_75
                                                                    [check_sig_75
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])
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
                                                                    (lam sigs_73
                                                                    (lam pkh_74
                                                                    [(lam empty_77
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_77
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_79
                                                                    [(lam match_81
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_81
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_83
                                                                    [self
                                                                    rest_83
                                                                    pkh_74])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_73]])]))
                                                                    [(builtin equalsData)
                                                                    sig_79
                                                                    pkh_74]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_73]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_73]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_93]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_92]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_91]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_90]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_89]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_88]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_87]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_86]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_85]])
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_103]])
                                                               [(builtin unConstrData)
                                                                 CONTROL_CONTEXT]]])
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_326
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_326
                                                                    (con integer 2)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]
                                                               (delay
                                                                 [(lam ignore_179
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_156_int_160
                                                                    [(lam gt_result_161
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_161
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_156_int_160]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_ISSUER_PKH_uw_163
                                                                    [(lam WS_NEW_MASTER_PKH_uw_165
                                                                    [(lam WS_NEW_MINTER_PKH_uw_167
                                                                    [(lam WS_NEW_MINTER_QUOTA
                                                                    [(lam WS_NEW_PAUSED_uw_177
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_396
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
                                                                    [(lam pair_434
                                                                    [(lam txfields_428
                                                                    [(lam tl_429
                                                                    [(lam tl_430
                                                                    [(lam ash_outs_d_398
                                                                    [(lam ash_outs_l_399
                                                                    [(lam ash_out_400
                                                                    [(lam pair_423
                                                                    [(lam ash_out_fields_401
                                                                    [(lam ash_addr_402
                                                                    [(lam ash_addr_pair_403
                                                                    [(lam ash_addr_fields_404
                                                                    [(lam ash_pc_405
                                                                    [(lam ash_pc_pair_406
                                                                    [(lam ash_pc_tag_407
                                                                    [(lam ash_is_script_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_410
                                                                    (delay
                                                                    [(lam ash_pc_fields_408
                                                                    [(lam ash_hash_409
                                                                    [(lam ash_hash_eq_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_411
                                                                    (delay
                                                                    [(lam adatum_f_451
                                                                    [(lam adatum_f_452
                                                                    [(lam adatum_f_453
                                                                    [(lam adatum_f_454
                                                                    [(lam adatum_f_455
                                                                    [(lam adatum_nil_445
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_l_461
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_exp_448
                                                                    [(lam pair_484
                                                                    [(lam txfields_478
                                                                    [(lam tl_479
                                                                    [(lam tl_480
                                                                    [(lam outputs_d_437
                                                                    [(lam outputs_l_438
                                                                    [(lam txout_439
                                                                    [(lam pair_473
                                                                    [(lam outfields_440
                                                                    [(lam tl_468
                                                                    [(lam tl_469
                                                                    [(lam outdatum_441
                                                                    [(lam dpair_442
                                                                    [(lam dfields_443
                                                                    [(lam adatum_444
                                                                    [(lam eq_449
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_449
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_554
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
                                                                    [(lam voa_outer_p_517
                                                                    [(lam lookup_fn_537
                                                                    [lookup_fn_537
                                                                    voa_outer_p_517])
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
                                                                    (lam lookup_lst_538
                                                                    [(lam lookup_empty_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_539
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_540
                                                                    [(lam lookup_key_541
                                                                    [(lam lookup_match_542
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_542
                                                                    (delay
                                                                    [(lam voa_inner_m_518
                                                                    [(lam voa_inner_p_519
                                                                    [(lam lookup_fn_523
                                                                    [lookup_fn_523
                                                                    voa_inner_p_519])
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
                                                                    (lam lookup_lst_524
                                                                    [(lam lookup_empty_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_525
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_526
                                                                    [(lam lookup_key_527
                                                                    [(lam lookup_match_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_528
                                                                    (delay
                                                                    [(lam voa_amount_d_520
                                                                    [(builtin unIData)
                                                                    voa_amount_d_520])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_526]])
                                                                    (delay
                                                                    [(lam lookup_tail_529
                                                                    [lookup_self
                                                                    lookup_tail_529])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_524]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_527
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
                                                                    CONTROL_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_526]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_524]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_524]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_540]])
                                                                    (delay
                                                                    [(lam lookup_tail_543
                                                                    [lookup_self
                                                                    lookup_tail_543])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_538]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_541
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
                                                                    CONTROL_DATUM]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_540]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_538]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_538]]))]])
                                                                    [(lam pair_514
                                                                    [(lam txfields_504
                                                                    [(lam tl_505
                                                                    [(lam tl_506
                                                                    [(lam tl_507
                                                                    [(lam tl_508
                                                                    [(lam vom_mint_d_501
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_501])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_507]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_506]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_505]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_504]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_514]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_444
                                                                    adatum_exp_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_443]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_442]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_469]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_473]])
                                                                    [(builtin unConstrData)
                                                                    txout_439]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_438]])
                                                                    [(builtin unListData)
                                                                    outputs_d_437]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_480]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_478]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_484]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_451
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_452
                                                                    adatum_l_462]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_453
                                                                    adatum_l_461]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_454
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_455
                                                                    adatum_l_459]])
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
                                                                    CONTROL_DATUM]]]]]]]]
                                                                    adatum_l_458]])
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
                                                                    CONTROL_DATUM]]]]]]]]]
                                                                    adatum_nil_445]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_PAUSED_uw_177]])
                                                                    [(builtin iData)
                                                                    WS_NEW_MINTER_QUOTA]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MINTER_PKH_uw_167]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MASTER_PKH_uw_165]])
                                                                    [(builtin bData)
                                                                    WS_NEW_ISSUER_PKH_uw_163]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_409
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_406]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_407
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_406]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_404]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_403]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_402]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_401]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_423]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_400]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_399]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_398]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_429]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_428]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])]))
                                                                    [(lam pair_389
                                                                    [(lam txfields_383
                                                                    [(lam tl_384
                                                                    [(lam tl_385
                                                                    [(lam cto_outs_d_338
                                                                    [(lam cto_outs_l_339
                                                                    [(lam cto_walker_340
                                                                    [cto_walker_340
                                                                    cto_outs_l_339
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
                                                                    (lam cto_self_341
                                                                    (lam cto_lst_342
                                                                    (lam cto_acc_343
                                                                    [(lam cto_empty_357
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_357
                                                                    (delay
                                                                    cto_acc_343)
                                                                    (delay
                                                                    [(lam cto_head_346
                                                                    [(lam pair_378
                                                                    [(lam cto_toflds_347
                                                                    [(lam cto_addr_348
                                                                    [(lam pair_374
                                                                    [(lam cto_aflds_349
                                                                    [(lam cto_cred_350
                                                                    [(lam cto_cpair_351
                                                                    [(lam cto_ctag_352
                                                                    [(lam cto_isscr_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_358
                                                                    (delay
                                                                    [(lam cto_cflds_353
                                                                    [(lam cto_hash_354
                                                                    [(lam cto_hashe_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_359
                                                                    (delay
                                                                    [(lam cto_acc1_355
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc1_355])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_343
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_354
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_353]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_351]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_352
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_351]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_350]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_349]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_374]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_348]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_378]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_346]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_342]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_342]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_384]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_389]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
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
                                                                    CONTROL_DATUM]]]]]]]]])
                                                                    [(lam x_170_int_173
                                                                    [(lam y_171_int_174
                                                                    [(builtin addInteger)
                                                                    x_170_int_173
                                                                    y_171_int_174])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]])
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
                                                                    CONTROL_DATUM]]]]]]]]])
                                                                    [(builtin unBData)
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
                                                                    CONTROL_DATUM]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])]))
                                                                   [(lam pair_153
                                                                    [(lam txfields_135
                                                                    [(lam tl_136
                                                                    [(lam tl_137
                                                                    [(lam tl_138
                                                                    [(lam tl_139
                                                                    [(lam tl_140
                                                                    [(lam tl_141
                                                                    [(lam tl_142
                                                                    [(lam tl_143
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_125
                                                                    [check_sig_125
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])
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
                                                                    (lam sigs_123
                                                                    (lam pkh_124
                                                                    [(lam empty_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_127
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_129
                                                                    [(lam match_131
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_131
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_133
                                                                    [self
                                                                    rest_133
                                                                    pkh_124])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_123]])]))
                                                                    [(builtin equalsData)
                                                                    sig_129
                                                                    pkh_124]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_123]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_123]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_143]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_142]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_141]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_140]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_139]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_138]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_137]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_136]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_135]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_153]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_321
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_321
                                                                    (con integer 3)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_221
                                                                    [(lam WS_NEW_ISSUER_PKH_uw_213
                                                                    [(lam WS_NEW_MASTER_PKH_uw_215
                                                                    [(lam WS_NEW_MINTER_PKH_uw_217
                                                                    [(lam WS_NEW_MINTER_QUOTA_uw_219
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_396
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
                                                                    [(lam pair_434
                                                                    [(lam txfields_428
                                                                    [(lam tl_429
                                                                    [(lam tl_430
                                                                    [(lam ash_outs_d_398
                                                                    [(lam ash_outs_l_399
                                                                    [(lam ash_out_400
                                                                    [(lam pair_423
                                                                    [(lam ash_out_fields_401
                                                                    [(lam ash_addr_402
                                                                    [(lam ash_addr_pair_403
                                                                    [(lam ash_addr_fields_404
                                                                    [(lam ash_pc_405
                                                                    [(lam ash_pc_pair_406
                                                                    [(lam ash_pc_tag_407
                                                                    [(lam ash_is_script_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_410
                                                                    (delay
                                                                    [(lam ash_pc_fields_408
                                                                    [(lam ash_hash_409
                                                                    [(lam ash_hash_eq_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_411
                                                                    (delay
                                                                    [(lam adatum_f_451
                                                                    [(lam adatum_f_452
                                                                    [(lam adatum_f_453
                                                                    [(lam adatum_f_454
                                                                    [(lam adatum_f_455
                                                                    [(lam adatum_nil_445
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_l_461
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_exp_448
                                                                    [(lam pair_484
                                                                    [(lam txfields_478
                                                                    [(lam tl_479
                                                                    [(lam tl_480
                                                                    [(lam outputs_d_437
                                                                    [(lam outputs_l_438
                                                                    [(lam txout_439
                                                                    [(lam pair_473
                                                                    [(lam outfields_440
                                                                    [(lam tl_468
                                                                    [(lam tl_469
                                                                    [(lam outdatum_441
                                                                    [(lam dpair_442
                                                                    [(lam dfields_443
                                                                    [(lam adatum_444
                                                                    [(lam eq_449
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_449
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_554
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
                                                                    [(lam voa_outer_p_517
                                                                    [(lam lookup_fn_537
                                                                    [lookup_fn_537
                                                                    voa_outer_p_517])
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
                                                                    (lam lookup_lst_538
                                                                    [(lam lookup_empty_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_539
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_540
                                                                    [(lam lookup_key_541
                                                                    [(lam lookup_match_542
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_542
                                                                    (delay
                                                                    [(lam voa_inner_m_518
                                                                    [(lam voa_inner_p_519
                                                                    [(lam lookup_fn_523
                                                                    [lookup_fn_523
                                                                    voa_inner_p_519])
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
                                                                    (lam lookup_lst_524
                                                                    [(lam lookup_empty_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_525
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_526
                                                                    [(lam lookup_key_527
                                                                    [(lam lookup_match_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_528
                                                                    (delay
                                                                    [(lam voa_amount_d_520
                                                                    [(builtin unIData)
                                                                    voa_amount_d_520])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_526]])
                                                                    (delay
                                                                    [(lam lookup_tail_529
                                                                    [lookup_self
                                                                    lookup_tail_529])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_524]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_527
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
                                                                    CONTROL_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_526]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_524]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_524]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_540]])
                                                                    (delay
                                                                    [(lam lookup_tail_543
                                                                    [lookup_self
                                                                    lookup_tail_543])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_538]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_541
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
                                                                    CONTROL_DATUM]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_540]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_538]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_538]]))]])
                                                                    [(lam pair_514
                                                                    [(lam txfields_504
                                                                    [(lam tl_505
                                                                    [(lam tl_506
                                                                    [(lam tl_507
                                                                    [(lam tl_508
                                                                    [(lam vom_mint_d_501
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_501])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_507]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_506]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_505]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_504]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_514]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_444
                                                                    adatum_exp_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_443]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_442]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_469]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_473]])
                                                                    [(builtin unConstrData)
                                                                    txout_439]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_438]])
                                                                    [(builtin unListData)
                                                                    outputs_d_437]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_480]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_478]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_484]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_451
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_452
                                                                    adatum_l_462]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_453
                                                                    adatum_l_461]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_454
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_455
                                                                    adatum_l_459]])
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
                                                                    CONTROL_DATUM]]]]]]]]
                                                                    adatum_l_458]])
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
                                                                    CONTROL_DATUM]]]]]]]]]
                                                                    adatum_nil_445]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    (con integer 1)]])
                                                                    [(builtin iData)
                                                                    WS_NEW_MINTER_QUOTA_uw_219]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MINTER_PKH_uw_217]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MASTER_PKH_uw_215]])
                                                                    [(builtin bData)
                                                                    WS_NEW_ISSUER_PKH_uw_213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_409
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_406]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_407
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_406]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_404]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_403]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_402]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_401]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_423]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_400]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_399]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_398]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_429]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_428]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])]))
                                                                    [(lam pair_389
                                                                    [(lam txfields_383
                                                                    [(lam tl_384
                                                                    [(lam tl_385
                                                                    [(lam cto_outs_d_338
                                                                    [(lam cto_outs_l_339
                                                                    [(lam cto_walker_340
                                                                    [cto_walker_340
                                                                    cto_outs_l_339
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
                                                                    (lam cto_self_341
                                                                    (lam cto_lst_342
                                                                    (lam cto_acc_343
                                                                    [(lam cto_empty_357
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_357
                                                                    (delay
                                                                    cto_acc_343)
                                                                    (delay
                                                                    [(lam cto_head_346
                                                                    [(lam pair_378
                                                                    [(lam cto_toflds_347
                                                                    [(lam cto_addr_348
                                                                    [(lam pair_374
                                                                    [(lam cto_aflds_349
                                                                    [(lam cto_cred_350
                                                                    [(lam cto_cpair_351
                                                                    [(lam cto_ctag_352
                                                                    [(lam cto_isscr_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_358
                                                                    (delay
                                                                    [(lam cto_cflds_353
                                                                    [(lam cto_hash_354
                                                                    [(lam cto_hashe_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_359
                                                                    (delay
                                                                    [(lam cto_acc1_355
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc1_355])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_343
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_354
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_353]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_351]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_352
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_351]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_350]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_349]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_374]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_348]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_378]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_346]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_342]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_342]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_384]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_389]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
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
                                                                    CONTROL_DATUM]]]]]]]])
                                                                    [(builtin unBData)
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
                                                                    CONTROL_DATUM]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])
                                                                    [(lam pair_210
                                                                    [(lam txfields_192
                                                                    [(lam tl_193
                                                                    [(lam tl_194
                                                                    [(lam tl_195
                                                                    [(lam tl_196
                                                                    [(lam tl_197
                                                                    [(lam tl_198
                                                                    [(lam tl_199
                                                                    [(lam tl_200
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_182
                                                                    [check_sig_182
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]])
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
                                                                    (lam sigs_180
                                                                    (lam pkh_181
                                                                    [(lam empty_184
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_184
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_186
                                                                    [(lam match_188
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_188
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_190
                                                                    [self
                                                                    rest_190
                                                                    pkh_181])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_180]])]))
                                                                    [(builtin equalsData)
                                                                    sig_186
                                                                    pkh_181]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_180]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_180]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_200]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_199]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_198]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_197]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_196]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_195]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_194]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_193]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_192]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_210]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_316
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_316
                                                                    (con integer 4)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_263
                                                                    [(lam WS_NEW_ISSUER_PKH_uw_255
                                                                    [(lam WS_NEW_MASTER_PKH_uw_257
                                                                    [(lam WS_NEW_MINTER_PKH_uw_259
                                                                    [(lam WS_NEW_MINTER_QUOTA_uw_261
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_396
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
                                                                    [(lam pair_434
                                                                    [(lam txfields_428
                                                                    [(lam tl_429
                                                                    [(lam tl_430
                                                                    [(lam ash_outs_d_398
                                                                    [(lam ash_outs_l_399
                                                                    [(lam ash_out_400
                                                                    [(lam pair_423
                                                                    [(lam ash_out_fields_401
                                                                    [(lam ash_addr_402
                                                                    [(lam ash_addr_pair_403
                                                                    [(lam ash_addr_fields_404
                                                                    [(lam ash_pc_405
                                                                    [(lam ash_pc_pair_406
                                                                    [(lam ash_pc_tag_407
                                                                    [(lam ash_is_script_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_410
                                                                    (delay
                                                                    [(lam ash_pc_fields_408
                                                                    [(lam ash_hash_409
                                                                    [(lam ash_hash_eq_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_411
                                                                    (delay
                                                                    [(lam adatum_f_451
                                                                    [(lam adatum_f_452
                                                                    [(lam adatum_f_453
                                                                    [(lam adatum_f_454
                                                                    [(lam adatum_f_455
                                                                    [(lam adatum_nil_445
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_l_461
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_exp_448
                                                                    [(lam pair_484
                                                                    [(lam txfields_478
                                                                    [(lam tl_479
                                                                    [(lam tl_480
                                                                    [(lam outputs_d_437
                                                                    [(lam outputs_l_438
                                                                    [(lam txout_439
                                                                    [(lam pair_473
                                                                    [(lam outfields_440
                                                                    [(lam tl_468
                                                                    [(lam tl_469
                                                                    [(lam outdatum_441
                                                                    [(lam dpair_442
                                                                    [(lam dfields_443
                                                                    [(lam adatum_444
                                                                    [(lam eq_449
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_449
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_554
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
                                                                    [(lam voa_outer_p_517
                                                                    [(lam lookup_fn_537
                                                                    [lookup_fn_537
                                                                    voa_outer_p_517])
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
                                                                    (lam lookup_lst_538
                                                                    [(lam lookup_empty_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_539
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_540
                                                                    [(lam lookup_key_541
                                                                    [(lam lookup_match_542
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_542
                                                                    (delay
                                                                    [(lam voa_inner_m_518
                                                                    [(lam voa_inner_p_519
                                                                    [(lam lookup_fn_523
                                                                    [lookup_fn_523
                                                                    voa_inner_p_519])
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
                                                                    (lam lookup_lst_524
                                                                    [(lam lookup_empty_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_525
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_526
                                                                    [(lam lookup_key_527
                                                                    [(lam lookup_match_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_528
                                                                    (delay
                                                                    [(lam voa_amount_d_520
                                                                    [(builtin unIData)
                                                                    voa_amount_d_520])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_526]])
                                                                    (delay
                                                                    [(lam lookup_tail_529
                                                                    [lookup_self
                                                                    lookup_tail_529])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_524]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_527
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
                                                                    CONTROL_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_526]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_524]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_524]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_540]])
                                                                    (delay
                                                                    [(lam lookup_tail_543
                                                                    [lookup_self
                                                                    lookup_tail_543])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_538]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_541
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
                                                                    CONTROL_DATUM]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_540]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_538]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_538]]))]])
                                                                    [(lam pair_514
                                                                    [(lam txfields_504
                                                                    [(lam tl_505
                                                                    [(lam tl_506
                                                                    [(lam tl_507
                                                                    [(lam tl_508
                                                                    [(lam vom_mint_d_501
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_501])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_507]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_506]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_505]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_504]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_514]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_444
                                                                    adatum_exp_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_443]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_442]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_469]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_473]])
                                                                    [(builtin unConstrData)
                                                                    txout_439]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_438]])
                                                                    [(builtin unListData)
                                                                    outputs_d_437]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_480]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_478]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_484]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_451
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_452
                                                                    adatum_l_462]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_453
                                                                    adatum_l_461]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_454
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_455
                                                                    adatum_l_459]])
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
                                                                    CONTROL_DATUM]]]]]]]]
                                                                    adatum_l_458]])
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
                                                                    CONTROL_DATUM]]]]]]]]]
                                                                    adatum_nil_445]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    (con integer 0)]])
                                                                    [(builtin iData)
                                                                    WS_NEW_MINTER_QUOTA_uw_261]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MINTER_PKH_uw_259]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MASTER_PKH_uw_257]])
                                                                    [(builtin bData)
                                                                    WS_NEW_ISSUER_PKH_uw_255]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_409
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_406]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_407
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_406]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_404]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_403]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_402]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_401]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_423]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_400]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_399]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_398]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_429]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_428]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])]))
                                                                    [(lam pair_389
                                                                    [(lam txfields_383
                                                                    [(lam tl_384
                                                                    [(lam tl_385
                                                                    [(lam cto_outs_d_338
                                                                    [(lam cto_outs_l_339
                                                                    [(lam cto_walker_340
                                                                    [cto_walker_340
                                                                    cto_outs_l_339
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
                                                                    (lam cto_self_341
                                                                    (lam cto_lst_342
                                                                    (lam cto_acc_343
                                                                    [(lam cto_empty_357
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_357
                                                                    (delay
                                                                    cto_acc_343)
                                                                    (delay
                                                                    [(lam cto_head_346
                                                                    [(lam pair_378
                                                                    [(lam cto_toflds_347
                                                                    [(lam cto_addr_348
                                                                    [(lam pair_374
                                                                    [(lam cto_aflds_349
                                                                    [(lam cto_cred_350
                                                                    [(lam cto_cpair_351
                                                                    [(lam cto_ctag_352
                                                                    [(lam cto_isscr_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_358
                                                                    (delay
                                                                    [(lam cto_cflds_353
                                                                    [(lam cto_hash_354
                                                                    [(lam cto_hashe_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_359
                                                                    (delay
                                                                    [(lam cto_acc1_355
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc1_355])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_343
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_354
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_353]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_351]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_352
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_351]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_350]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_349]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_374]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_348]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_378]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_346]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_342]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_342]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_384]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_389]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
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
                                                                    CONTROL_DATUM]]]]]]]])
                                                                    [(builtin unBData)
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
                                                                    CONTROL_DATUM]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])
                                                                    [(lam pair_252
                                                                    [(lam txfields_234
                                                                    [(lam tl_235
                                                                    [(lam tl_236
                                                                    [(lam tl_237
                                                                    [(lam tl_238
                                                                    [(lam tl_239
                                                                    [(lam tl_240
                                                                    [(lam tl_241
                                                                    [(lam tl_242
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_224
                                                                    [check_sig_224
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]])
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
                                                                    (lam sigs_222
                                                                    (lam pkh_223
                                                                    [(lam empty_226
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_226
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_228
                                                                    [(lam match_230
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_230
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_232
                                                                    [self
                                                                    rest_232
                                                                    pkh_223])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_222]])]))
                                                                    [(builtin equalsData)
                                                                    sig_228
                                                                    pkh_223]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_222]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_222]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_242]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_241]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_240]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_239]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_238]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_237]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_236]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_235]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_234]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_252]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_311
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_311
                                                                    (con integer 5)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_307
                                                                    [(lam WS_NEW_ISSUER_PKH_uw_297
                                                                    [(lam WS_NEW_MASTER_PKH_uw_299
                                                                    [(lam WS_NEW_MINTER_PKH_uw_301
                                                                    [(lam WS_NEW_MINTER_QUOTA_uw_303
                                                                    [(lam WS_NEW_PAUSED_uw_305
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_396
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_396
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
                                                                    [(lam pair_434
                                                                    [(lam txfields_428
                                                                    [(lam tl_429
                                                                    [(lam tl_430
                                                                    [(lam ash_outs_d_398
                                                                    [(lam ash_outs_l_399
                                                                    [(lam ash_out_400
                                                                    [(lam pair_423
                                                                    [(lam ash_out_fields_401
                                                                    [(lam ash_addr_402
                                                                    [(lam ash_addr_pair_403
                                                                    [(lam ash_addr_fields_404
                                                                    [(lam ash_pc_405
                                                                    [(lam ash_pc_pair_406
                                                                    [(lam ash_pc_tag_407
                                                                    [(lam ash_is_script_410
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_410
                                                                    (delay
                                                                    [(lam ash_pc_fields_408
                                                                    [(lam ash_hash_409
                                                                    [(lam ash_hash_eq_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_411
                                                                    (delay
                                                                    [(lam adatum_f_451
                                                                    [(lam adatum_f_452
                                                                    [(lam adatum_f_453
                                                                    [(lam adatum_f_454
                                                                    [(lam adatum_f_455
                                                                    [(lam adatum_nil_445
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_l_461
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_exp_448
                                                                    [(lam pair_484
                                                                    [(lam txfields_478
                                                                    [(lam tl_479
                                                                    [(lam tl_480
                                                                    [(lam outputs_d_437
                                                                    [(lam outputs_l_438
                                                                    [(lam txout_439
                                                                    [(lam pair_473
                                                                    [(lam outfields_440
                                                                    [(lam tl_468
                                                                    [(lam tl_469
                                                                    [(lam outdatum_441
                                                                    [(lam dpair_442
                                                                    [(lam dfields_443
                                                                    [(lam adatum_444
                                                                    [(lam eq_449
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_449
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_554
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_554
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
                                                                    [(lam voa_outer_p_517
                                                                    [(lam lookup_fn_537
                                                                    [lookup_fn_537
                                                                    voa_outer_p_517])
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
                                                                    (lam lookup_lst_538
                                                                    [(lam lookup_empty_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_539
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_540
                                                                    [(lam lookup_key_541
                                                                    [(lam lookup_match_542
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_542
                                                                    (delay
                                                                    [(lam voa_inner_m_518
                                                                    [(lam voa_inner_p_519
                                                                    [(lam lookup_fn_523
                                                                    [lookup_fn_523
                                                                    voa_inner_p_519])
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
                                                                    (lam lookup_lst_524
                                                                    [(lam lookup_empty_525
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_525
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_526
                                                                    [(lam lookup_key_527
                                                                    [(lam lookup_match_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_528
                                                                    (delay
                                                                    [(lam voa_amount_d_520
                                                                    [(builtin unIData)
                                                                    voa_amount_d_520])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_526]])
                                                                    (delay
                                                                    [(lam lookup_tail_529
                                                                    [lookup_self
                                                                    lookup_tail_529])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_524]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_527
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
                                                                    CONTROL_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_526]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_524]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_524]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_540]])
                                                                    (delay
                                                                    [(lam lookup_tail_543
                                                                    [lookup_self
                                                                    lookup_tail_543])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_538]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_541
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
                                                                    CONTROL_DATUM]]]]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_540]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_538]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_538]]))]])
                                                                    [(lam pair_514
                                                                    [(lam txfields_504
                                                                    [(lam tl_505
                                                                    [(lam tl_506
                                                                    [(lam tl_507
                                                                    [(lam tl_508
                                                                    [(lam vom_mint_d_501
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_501])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_507]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_506]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_505]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_504]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_514]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_444
                                                                    adatum_exp_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_443]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_442]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_469]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_468]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_473]])
                                                                    [(builtin unConstrData)
                                                                    txout_439]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_438]])
                                                                    [(builtin unListData)
                                                                    outputs_d_437]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_480]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_479]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_478]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_484]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_451
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_452
                                                                    adatum_l_462]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_453
                                                                    adatum_l_461]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_454
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_455
                                                                    adatum_l_459]])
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
                                                                    CONTROL_DATUM]]]]]]]]
                                                                    adatum_l_458]])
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
                                                                    CONTROL_DATUM]]]]]]]]]
                                                                    adatum_nil_445]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_PAUSED_uw_305]])
                                                                    [(builtin iData)
                                                                    WS_NEW_MINTER_QUOTA_uw_303]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MINTER_PKH_uw_301]])
                                                                    [(builtin bData)
                                                                    WS_NEW_MASTER_PKH_uw_299]])
                                                                    [(builtin bData)
                                                                    WS_NEW_ISSUER_PKH_uw_297]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_409
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_406]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_407
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_406]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_404]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_403]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_402]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_401]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_423]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_400]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_399]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_398]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_429]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_428]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_434]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]])]))
                                                                    [(lam pair_389
                                                                    [(lam txfields_383
                                                                    [(lam tl_384
                                                                    [(lam tl_385
                                                                    [(lam cto_outs_d_338
                                                                    [(lam cto_outs_l_339
                                                                    [(lam cto_walker_340
                                                                    [cto_walker_340
                                                                    cto_outs_l_339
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
                                                                    (lam cto_self_341
                                                                    (lam cto_lst_342
                                                                    (lam cto_acc_343
                                                                    [(lam cto_empty_357
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_357
                                                                    (delay
                                                                    cto_acc_343)
                                                                    (delay
                                                                    [(lam cto_head_346
                                                                    [(lam pair_378
                                                                    [(lam cto_toflds_347
                                                                    [(lam cto_addr_348
                                                                    [(lam pair_374
                                                                    [(lam cto_aflds_349
                                                                    [(lam cto_cred_350
                                                                    [(lam cto_cpair_351
                                                                    [(lam cto_ctag_352
                                                                    [(lam cto_isscr_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_358
                                                                    (delay
                                                                    [(lam cto_cflds_353
                                                                    [(lam cto_hash_354
                                                                    [(lam cto_hashe_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_359
                                                                    (delay
                                                                    [(lam cto_acc1_355
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc1_355])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_343
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_354
                                                                    CONTROL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_353]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_351]])
                                                                    (delay
                                                                    [(lam cto_tail_356
                                                                    [cto_self_341
                                                                    cto_tail_356
                                                                    cto_acc_343])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_342]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_352
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_351]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_350]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_349]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_374]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_348]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_347]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_378]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_346]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_342]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_342]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_384]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_389]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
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
                                                                    CONTROL_DATUM]]]]]]]]])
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
                                                                    CONTROL_DATUM]]]]]]]])
                                                                    [(builtin unBData)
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
                                                                    CONTROL_DATUM]]]]]]])
                                                                    [(builtin unBData)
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
                                                                    CONTROL_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]]])
                                                                    [(lam pair_294
                                                                    [(lam txfields_276
                                                                    [(lam tl_277
                                                                    [(lam tl_278
                                                                    [(lam tl_279
                                                                    [(lam tl_280
                                                                    [(lam tl_281
                                                                    [(lam tl_282
                                                                    [(lam tl_283
                                                                    [(lam tl_284
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_266
                                                                    [check_sig_266
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    CONTROL_DATUM]]]])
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
                                                                    (lam sigs_264
                                                                    (lam pkh_265
                                                                    [(lam empty_268
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_268
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_270
                                                                    [(lam match_272
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_272
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_274
                                                                    [self
                                                                    rest_274
                                                                    pkh_265])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_264]])]))
                                                                    [(builtin equalsData)
                                                                    sig_270
                                                                    pkh_265]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_264]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_264]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_284]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_283]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_282]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_281]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_280]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_279]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_278]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_277]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_276]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_294]])
                                                                    [(builtin unConstrData)
                                                                    CONTROL_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))]))]))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe66666666)]])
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