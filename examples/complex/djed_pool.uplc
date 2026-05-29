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
                                               [(lam WS_LIABILITIES
                                                  [(lam WS_EQUITY
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_326
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_326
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
                                                                 [(lam WS_LOVELACE_EXPECTED
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_16_int_20
                                                                    [(lam eq_result_21
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_21
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_16_int_20
                                                                    WS_LOVELACE_EXPECTED]])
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
                                                                    [(lam WS_NEW_RESERVES
                                                                    [(lam WS_NEW_SC_SUPPLY
                                                                    [(lam WS_NEW_RC_SUPPLY_uw_39
                                                                    [(lam WS_EXPECTED_SC_uw_41
                                                                    [(lam WS_NEW_LIABILITIES
                                                                    [(lam WS_RATIO_LHS
                                                                    [(lam WS_RATIO_MIN_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_RATIO_LHS
                                                                    WS_RATIO_MIN_RHS]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_386
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_386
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
                                                                    [(lam pair_424
                                                                    [(lam txfields_418
                                                                    [(lam tl_419
                                                                    [(lam tl_420
                                                                    [(lam ash_outs_d_388
                                                                    [(lam ash_outs_l_389
                                                                    [(lam ash_out_390
                                                                    [(lam pair_413
                                                                    [(lam ash_out_fields_391
                                                                    [(lam ash_addr_392
                                                                    [(lam ash_addr_pair_393
                                                                    [(lam ash_addr_fields_394
                                                                    [(lam ash_pc_395
                                                                    [(lam ash_pc_pair_396
                                                                    [(lam ash_pc_tag_397
                                                                    [(lam ash_is_script_400
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_400
                                                                    (delay
                                                                    [(lam ash_pc_fields_398
                                                                    [(lam ash_hash_399
                                                                    [(lam ash_hash_eq_401
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_401
                                                                    (delay
                                                                    [(lam adatum_f_446
                                                                    [(lam adatum_f_447
                                                                    [(lam adatum_f_448
                                                                    [(lam adatum_nil_435
                                                                    [(lam adatum_l_451
                                                                    [(lam adatum_l_452
                                                                    [(lam adatum_l_453
                                                                    [(lam adatum_l_454
                                                                    [(lam adatum_l_455
                                                                    [(lam adatum_l_456
                                                                    [(lam adatum_l_457
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_exp_438
                                                                    [(lam pair_480
                                                                    [(lam txfields_474
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outputs_d_427
                                                                    [(lam outputs_l_428
                                                                    [(lam txout_429
                                                                    [(lam pair_469
                                                                    [(lam outfields_430
                                                                    [(lam tl_464
                                                                    [(lam tl_465
                                                                    [(lam outdatum_431
                                                                    [(lam dpair_432
                                                                    [(lam dfields_433
                                                                    [(lam adatum_434
                                                                    [(lam eq_439
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_439
                                                                    (delay
                                                                    [(lam WS_ACTUAL_LOV
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_601
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_LOV
                                                                    WS_NEW_RESERVES]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SC_MINT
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
                                                                    WS_ACTUAL_SC_MINT
                                                                    WS_EXPECTED_SC_uw_41]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_RC_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_709
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_709
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_RC_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_672
                                                                    [(lam lookup_fn_692
                                                                    [lookup_fn_692
                                                                    voa_outer_p_672])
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
                                                                    (lam lookup_lst_693
                                                                    [(lam lookup_empty_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_694
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_695
                                                                    [(lam lookup_key_696
                                                                    [(lam lookup_match_697
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_697
                                                                    (delay
                                                                    [(lam voa_inner_m_673
                                                                    [(lam voa_inner_p_674
                                                                    [(lam lookup_fn_678
                                                                    [lookup_fn_678
                                                                    voa_inner_p_674])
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
                                                                    (lam lookup_lst_679
                                                                    [(lam lookup_empty_680
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_680
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_681
                                                                    [(lam lookup_key_682
                                                                    [(lam lookup_match_683
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_683
                                                                    (delay
                                                                    [(lam voa_amount_d_675
                                                                    [(builtin unIData)
                                                                    voa_amount_d_675])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_681]])
                                                                    (delay
                                                                    [(lam lookup_tail_684
                                                                    [lookup_self
                                                                    lookup_tail_684])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_679]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_682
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_679]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_679]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_673]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_695]])
                                                                    (delay
                                                                    [(lam lookup_tail_698
                                                                    [lookup_self
                                                                    lookup_tail_698])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_693]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_696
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
                                                                    lookup_head_p_695]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_693]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_693]]))]])
                                                                    [(lam pair_669
                                                                    [(lam txfields_659
                                                                    [(lam tl_660
                                                                    [(lam tl_661
                                                                    [(lam tl_662
                                                                    [(lam tl_663
                                                                    [(lam vom_mint_d_656
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_656])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_663]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_662]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_661]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_660]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_659]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_669]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_618
                                                                    [(lam lookup_fn_638
                                                                    [lookup_fn_638
                                                                    voa_outer_p_618])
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
                                                                    (lam lookup_lst_639
                                                                    [(lam lookup_empty_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_640
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_641
                                                                    [(lam lookup_key_642
                                                                    [(lam lookup_match_643
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_643
                                                                    (delay
                                                                    [(lam voa_inner_m_619
                                                                    [(lam voa_inner_p_620
                                                                    [(lam lookup_fn_624
                                                                    [lookup_fn_624
                                                                    voa_inner_p_620])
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
                                                                    (lam lookup_lst_625
                                                                    [(lam lookup_empty_626
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_626
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_627
                                                                    [(lam lookup_key_628
                                                                    [(lam lookup_match_629
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_629
                                                                    (delay
                                                                    [(lam voa_amount_d_621
                                                                    [(builtin unIData)
                                                                    voa_amount_d_621])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_627]])
                                                                    (delay
                                                                    [(lam lookup_tail_630
                                                                    [lookup_self
                                                                    lookup_tail_630])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_625]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_628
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
                                                                    lookup_head_p_627]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_625]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_625]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_619]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_641]])
                                                                    (delay
                                                                    [(lam lookup_tail_644
                                                                    [lookup_self
                                                                    lookup_tail_644])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_639]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_642
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_641]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_639]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_639]]))]])
                                                                    [(lam pair_615
                                                                    [(lam txfields_605
                                                                    [(lam tl_606
                                                                    [(lam tl_607
                                                                    [(lam tl_608
                                                                    [(lam tl_609
                                                                    [(lam vom_mint_d_602
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_602])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_609]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_608]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_607]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_606]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_605]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_615]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_510
                                                                    [(lam sov_name_b_511
                                                                    [(lam pair_594
                                                                    [(lam txfields_588
                                                                    [(lam tl_589
                                                                    [(lam tl_590
                                                                    [(lam sov_outs_d_502
                                                                    [(lam sov_outs_l_503
                                                                    [(lam sov_walker_504
                                                                    [sov_walker_504
                                                                    sov_outs_l_503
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
                                                                    (lam sov_self_505
                                                                    (lam sov_lst_506
                                                                    (lam sov_acc_507
                                                                    [(lam sov_empty_526
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_526
                                                                    (delay
                                                                    sov_acc_507)
                                                                    (delay
                                                                    [(lam sov_head_512
                                                                    [(lam pair_583
                                                                    [(lam sov_toflds_513
                                                                    [(lam sov_addr_514
                                                                    [(lam pair_579
                                                                    [(lam sov_aflds_515
                                                                    [(lam sov_cred_516
                                                                    [(lam sov_cpair_517
                                                                    [(lam sov_ctag_518
                                                                    [(lam sov_isscr_527
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_527
                                                                    (delay
                                                                    [(lam sov_cflds_519
                                                                    [(lam sov_ahash_520
                                                                    [(lam sov_hashe_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_528
                                                                    (delay
                                                                    [(lam tl_569
                                                                    [(lam sov_val_521
                                                                    [(lam sov_outer_522
                                                                    [(lam sov_amt_523
                                                                    [(lam sov_acc1_524
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc1_524])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_507
                                                                    sov_amt_523]])
                                                                    [(lam lookup_fn_555
                                                                    [lookup_fn_555
                                                                    sov_outer_522])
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
                                                                    (lam lookup_lst_556
                                                                    [(lam lookup_empty_557
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_557
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_558
                                                                    [(lam lookup_key_559
                                                                    [(lam lookup_match_560
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_560
                                                                    (delay
                                                                    [(lam voa_inner_m_536
                                                                    [(lam voa_inner_p_537
                                                                    [(lam lookup_fn_541
                                                                    [lookup_fn_541
                                                                    voa_inner_p_537])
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
                                                                    (lam lookup_lst_542
                                                                    [(lam lookup_empty_543
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_543
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_544
                                                                    [(lam lookup_key_545
                                                                    [(lam lookup_match_546
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_546
                                                                    (delay
                                                                    [(lam voa_amount_d_538
                                                                    [(builtin unIData)
                                                                    voa_amount_d_538])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_544]])
                                                                    (delay
                                                                    [(lam lookup_tail_547
                                                                    [lookup_self
                                                                    lookup_tail_547])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_542]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_545
                                                                    sov_name_b_511]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_544]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_542]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_542]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_536]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_558]])
                                                                    (delay
                                                                    [(lam lookup_tail_561
                                                                    [lookup_self
                                                                    lookup_tail_561])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_556]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_559
                                                                    sov_policy_b_510]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_556]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_556]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_569]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_513]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_520
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_519]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_517]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_518
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_517]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_516]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_515]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_579]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_514]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_513]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_583]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_512]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_506]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_506]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_590]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_589]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_588]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_434
                                                                    adatum_exp_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_433]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_432]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_431]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_464]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_430]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_469]])
                                                                    [(builtin unConstrData)
                                                                    txout_429]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_428]])
                                                                    [(builtin unListData)
                                                                    outputs_d_427]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_474]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_459]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_457]])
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
                                                                    adatum_l_456]])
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
                                                                    adatum_l_455]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_446
                                                                    adatum_l_454]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_447
                                                                    adatum_l_453]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_448
                                                                    adatum_l_452]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]
                                                                    adatum_l_451]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]
                                                                    adatum_nil_435]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RC_SUPPLY_uw_39]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SC_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVES]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_399
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_398]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_396]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_397
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_396]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_394]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_393]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_392]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_391]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_390]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_389]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_388]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_419]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_418]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_379
                                                                    [(lam txfields_373
                                                                    [(lam tl_374
                                                                    [(lam tl_375
                                                                    [(lam cto_outs_d_328
                                                                    [(lam cto_outs_l_329
                                                                    [(lam cto_walker_330
                                                                    [cto_walker_330
                                                                    cto_outs_l_329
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
                                                                    (lam cto_self_331
                                                                    (lam cto_lst_332
                                                                    (lam cto_acc_333
                                                                    [(lam cto_empty_347
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_347
                                                                    (delay
                                                                    cto_acc_333)
                                                                    (delay
                                                                    [(lam cto_head_336
                                                                    [(lam pair_368
                                                                    [(lam cto_toflds_337
                                                                    [(lam cto_addr_338
                                                                    [(lam pair_364
                                                                    [(lam cto_aflds_339
                                                                    [(lam cto_cred_340
                                                                    [(lam cto_cpair_341
                                                                    [(lam cto_ctag_342
                                                                    [(lam cto_isscr_348
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_348
                                                                    (delay
                                                                    [(lam cto_cflds_343
                                                                    [(lam cto_hash_344
                                                                    [(lam cto_hashe_349
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_349
                                                                    (delay
                                                                    [(lam cto_acc1_345
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc1_345])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_333
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_344
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_343]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_341]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_342
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_341]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_340]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_339]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_364]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_337]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_368]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_336]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_332]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_332]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_328]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(lam y_55_int_57
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_LIABILITIES
                                                                    y_55_int_57])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_RESERVES
                                                                    (con integer 10000)]])
                                                                    [(lam y_45_int_47
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_SC_SUPPLY
                                                                    y_45_int_47])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]])
                                                                    [(lam x_32_int_35
                                                                    [(lam y_33_int_36
                                                                    [(builtin addInteger)
                                                                    x_32_int_35
                                                                    y_33_int_36])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]])
                                                                    [(lam x_24_int_27
                                                                    [(lam y_25_int_28
                                                                    [(builtin addInteger)
                                                                    x_24_int_27
                                                                    y_25_int_28])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]])]))
                                                                   [(lam x_9_int_12
                                                                    [(lam y_10_int_13
                                                                    [(builtin multiplyInteger)
                                                                    x_9_int_12
                                                                    y_10_int_13])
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
                                                                    POOL_REDEEMER]]]]]]])]))
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_321
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_321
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
                                                                    [(lam x_63_int_67
                                                                    [(lam gt_result_68
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_68
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_63_int_67]])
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
                                                                    [(lam x_70_int_74
                                                                    [(lam y_71_int_75
                                                                    [(builtin lessThanInteger)
                                                                    y_71_int_75
                                                                    x_70_int_74])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOVELACE_EXPECTED
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_86_int_90
                                                                    [(lam eq_result_91
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_91
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_86_int_90
                                                                    WS_LOVELACE_EXPECTED]])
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
                                                                    [(lam x_93_int_97
                                                                    [(lam y_94_int_98
                                                                    [(builtin lessThanInteger)
                                                                    y_94_int_98
                                                                    x_93_int_97])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_RESERVES
                                                                    [(lam WS_NEW_SC_SUPPLY
                                                                    [(lam WS_NEW_RC_SUPPLY_uw_117
                                                                    [(lam WS_EXPECTED_SC
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_386
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_386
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
                                                                    [(lam pair_424
                                                                    [(lam txfields_418
                                                                    [(lam tl_419
                                                                    [(lam tl_420
                                                                    [(lam ash_outs_d_388
                                                                    [(lam ash_outs_l_389
                                                                    [(lam ash_out_390
                                                                    [(lam pair_413
                                                                    [(lam ash_out_fields_391
                                                                    [(lam ash_addr_392
                                                                    [(lam ash_addr_pair_393
                                                                    [(lam ash_addr_fields_394
                                                                    [(lam ash_pc_395
                                                                    [(lam ash_pc_pair_396
                                                                    [(lam ash_pc_tag_397
                                                                    [(lam ash_is_script_400
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_400
                                                                    (delay
                                                                    [(lam ash_pc_fields_398
                                                                    [(lam ash_hash_399
                                                                    [(lam ash_hash_eq_401
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_401
                                                                    (delay
                                                                    [(lam adatum_f_446
                                                                    [(lam adatum_f_447
                                                                    [(lam adatum_f_448
                                                                    [(lam adatum_nil_435
                                                                    [(lam adatum_l_451
                                                                    [(lam adatum_l_452
                                                                    [(lam adatum_l_453
                                                                    [(lam adatum_l_454
                                                                    [(lam adatum_l_455
                                                                    [(lam adatum_l_456
                                                                    [(lam adatum_l_457
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_exp_438
                                                                    [(lam pair_480
                                                                    [(lam txfields_474
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outputs_d_427
                                                                    [(lam outputs_l_428
                                                                    [(lam txout_429
                                                                    [(lam pair_469
                                                                    [(lam outfields_430
                                                                    [(lam tl_464
                                                                    [(lam tl_465
                                                                    [(lam outdatum_431
                                                                    [(lam dpair_432
                                                                    [(lam dfields_433
                                                                    [(lam adatum_434
                                                                    [(lam eq_439
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_439
                                                                    (delay
                                                                    [(lam WS_ACTUAL_LOV
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_601
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_LOV
                                                                    WS_NEW_RESERVES]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SC_MINT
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
                                                                    WS_ACTUAL_SC_MINT
                                                                    WS_EXPECTED_SC]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_RC_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_709
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_709
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_RC_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_672
                                                                    [(lam lookup_fn_692
                                                                    [lookup_fn_692
                                                                    voa_outer_p_672])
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
                                                                    (lam lookup_lst_693
                                                                    [(lam lookup_empty_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_694
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_695
                                                                    [(lam lookup_key_696
                                                                    [(lam lookup_match_697
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_697
                                                                    (delay
                                                                    [(lam voa_inner_m_673
                                                                    [(lam voa_inner_p_674
                                                                    [(lam lookup_fn_678
                                                                    [lookup_fn_678
                                                                    voa_inner_p_674])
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
                                                                    (lam lookup_lst_679
                                                                    [(lam lookup_empty_680
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_680
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_681
                                                                    [(lam lookup_key_682
                                                                    [(lam lookup_match_683
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_683
                                                                    (delay
                                                                    [(lam voa_amount_d_675
                                                                    [(builtin unIData)
                                                                    voa_amount_d_675])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_681]])
                                                                    (delay
                                                                    [(lam lookup_tail_684
                                                                    [lookup_self
                                                                    lookup_tail_684])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_679]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_682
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_679]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_679]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_673]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_695]])
                                                                    (delay
                                                                    [(lam lookup_tail_698
                                                                    [lookup_self
                                                                    lookup_tail_698])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_693]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_696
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
                                                                    lookup_head_p_695]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_693]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_693]]))]])
                                                                    [(lam pair_669
                                                                    [(lam txfields_659
                                                                    [(lam tl_660
                                                                    [(lam tl_661
                                                                    [(lam tl_662
                                                                    [(lam tl_663
                                                                    [(lam vom_mint_d_656
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_656])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_663]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_662]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_661]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_660]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_659]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_669]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_618
                                                                    [(lam lookup_fn_638
                                                                    [lookup_fn_638
                                                                    voa_outer_p_618])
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
                                                                    (lam lookup_lst_639
                                                                    [(lam lookup_empty_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_640
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_641
                                                                    [(lam lookup_key_642
                                                                    [(lam lookup_match_643
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_643
                                                                    (delay
                                                                    [(lam voa_inner_m_619
                                                                    [(lam voa_inner_p_620
                                                                    [(lam lookup_fn_624
                                                                    [lookup_fn_624
                                                                    voa_inner_p_620])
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
                                                                    (lam lookup_lst_625
                                                                    [(lam lookup_empty_626
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_626
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_627
                                                                    [(lam lookup_key_628
                                                                    [(lam lookup_match_629
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_629
                                                                    (delay
                                                                    [(lam voa_amount_d_621
                                                                    [(builtin unIData)
                                                                    voa_amount_d_621])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_627]])
                                                                    (delay
                                                                    [(lam lookup_tail_630
                                                                    [lookup_self
                                                                    lookup_tail_630])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_625]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_628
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
                                                                    lookup_head_p_627]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_625]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_625]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_619]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_641]])
                                                                    (delay
                                                                    [(lam lookup_tail_644
                                                                    [lookup_self
                                                                    lookup_tail_644])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_639]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_642
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_641]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_639]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_639]]))]])
                                                                    [(lam pair_615
                                                                    [(lam txfields_605
                                                                    [(lam tl_606
                                                                    [(lam tl_607
                                                                    [(lam tl_608
                                                                    [(lam tl_609
                                                                    [(lam vom_mint_d_602
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_602])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_609]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_608]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_607]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_606]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_605]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_615]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_510
                                                                    [(lam sov_name_b_511
                                                                    [(lam pair_594
                                                                    [(lam txfields_588
                                                                    [(lam tl_589
                                                                    [(lam tl_590
                                                                    [(lam sov_outs_d_502
                                                                    [(lam sov_outs_l_503
                                                                    [(lam sov_walker_504
                                                                    [sov_walker_504
                                                                    sov_outs_l_503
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
                                                                    (lam sov_self_505
                                                                    (lam sov_lst_506
                                                                    (lam sov_acc_507
                                                                    [(lam sov_empty_526
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_526
                                                                    (delay
                                                                    sov_acc_507)
                                                                    (delay
                                                                    [(lam sov_head_512
                                                                    [(lam pair_583
                                                                    [(lam sov_toflds_513
                                                                    [(lam sov_addr_514
                                                                    [(lam pair_579
                                                                    [(lam sov_aflds_515
                                                                    [(lam sov_cred_516
                                                                    [(lam sov_cpair_517
                                                                    [(lam sov_ctag_518
                                                                    [(lam sov_isscr_527
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_527
                                                                    (delay
                                                                    [(lam sov_cflds_519
                                                                    [(lam sov_ahash_520
                                                                    [(lam sov_hashe_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_528
                                                                    (delay
                                                                    [(lam tl_569
                                                                    [(lam sov_val_521
                                                                    [(lam sov_outer_522
                                                                    [(lam sov_amt_523
                                                                    [(lam sov_acc1_524
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc1_524])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_507
                                                                    sov_amt_523]])
                                                                    [(lam lookup_fn_555
                                                                    [lookup_fn_555
                                                                    sov_outer_522])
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
                                                                    (lam lookup_lst_556
                                                                    [(lam lookup_empty_557
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_557
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_558
                                                                    [(lam lookup_key_559
                                                                    [(lam lookup_match_560
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_560
                                                                    (delay
                                                                    [(lam voa_inner_m_536
                                                                    [(lam voa_inner_p_537
                                                                    [(lam lookup_fn_541
                                                                    [lookup_fn_541
                                                                    voa_inner_p_537])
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
                                                                    (lam lookup_lst_542
                                                                    [(lam lookup_empty_543
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_543
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_544
                                                                    [(lam lookup_key_545
                                                                    [(lam lookup_match_546
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_546
                                                                    (delay
                                                                    [(lam voa_amount_d_538
                                                                    [(builtin unIData)
                                                                    voa_amount_d_538])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_544]])
                                                                    (delay
                                                                    [(lam lookup_tail_547
                                                                    [lookup_self
                                                                    lookup_tail_547])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_542]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_545
                                                                    sov_name_b_511]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_544]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_542]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_542]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_536]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_558]])
                                                                    (delay
                                                                    [(lam lookup_tail_561
                                                                    [lookup_self
                                                                    lookup_tail_561])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_556]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_559
                                                                    sov_policy_b_510]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_556]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_556]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_569]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_513]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_520
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_519]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_517]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_518
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_517]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_516]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_515]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_579]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_514]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_513]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_583]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_512]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_506]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_506]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_590]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_589]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_588]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_434
                                                                    adatum_exp_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_433]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_432]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_431]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_464]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_430]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_469]])
                                                                    [(builtin unConstrData)
                                                                    txout_429]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_428]])
                                                                    [(builtin unListData)
                                                                    outputs_d_427]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_474]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_459]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_457]])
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
                                                                    adatum_l_456]])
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
                                                                    adatum_l_455]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_446
                                                                    adatum_l_454]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_447
                                                                    adatum_l_453]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_448
                                                                    adatum_l_452]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]
                                                                    adatum_l_451]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]
                                                                    adatum_nil_435]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RC_SUPPLY_uw_117]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SC_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVES]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_399
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_398]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_396]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_397
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_396]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_394]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_393]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_392]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_391]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_390]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_389]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_388]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_419]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_418]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_379
                                                                    [(lam txfields_373
                                                                    [(lam tl_374
                                                                    [(lam tl_375
                                                                    [(lam cto_outs_d_328
                                                                    [(lam cto_outs_l_329
                                                                    [(lam cto_walker_330
                                                                    [cto_walker_330
                                                                    cto_outs_l_329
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
                                                                    (lam cto_self_331
                                                                    (lam cto_lst_332
                                                                    (lam cto_acc_333
                                                                    [(lam cto_empty_347
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_347
                                                                    (delay
                                                                    cto_acc_333)
                                                                    (delay
                                                                    [(lam cto_head_336
                                                                    [(lam pair_368
                                                                    [(lam cto_toflds_337
                                                                    [(lam cto_addr_338
                                                                    [(lam pair_364
                                                                    [(lam cto_aflds_339
                                                                    [(lam cto_cred_340
                                                                    [(lam cto_cpair_341
                                                                    [(lam cto_ctag_342
                                                                    [(lam cto_isscr_348
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_348
                                                                    (delay
                                                                    [(lam cto_cflds_343
                                                                    [(lam cto_hash_344
                                                                    [(lam cto_hashe_349
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_349
                                                                    (delay
                                                                    [(lam cto_acc1_345
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc1_345])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_333
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_344
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_343]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_341]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_342
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_341]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_340]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_339]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_364]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_337]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_368]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_336]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_332]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_332]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_328]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam y_121_int_123
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_121_int_123])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]])
                                                                    [(lam x_110_int_113
                                                                    [(lam y_111_int_114
                                                                    [(builtin subtractInteger)
                                                                    x_110_int_113
                                                                    y_111_int_114])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]])
                                                                    [(lam x_102_int_105
                                                                    [(lam y_103_int_106
                                                                    [(builtin subtractInteger)
                                                                    x_102_int_105
                                                                    y_103_int_106])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]])]))]))
                                                                    [(lam x_79_int_82
                                                                    [(lam y_80_int_83
                                                                    [(builtin multiplyInteger)
                                                                    x_79_int_82
                                                                    y_80_int_83])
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
                                                                    POOL_REDEEMER]]]]]]])]))]))
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_316
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_316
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
                                                                    [(lam x_125_int_129
                                                                    [(lam gt_result_130
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_130
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_125_int_129]])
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
                                                                    [(lam x_132_int_136
                                                                    [(lam gt_result_137
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_137
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_132_int_136]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_143
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_143
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_EQUITY]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_CROSS_LHS
                                                                    [(lam WS_CROSS_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_162
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_162
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_CROSS_LHS
                                                                    WS_CROSS_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_RESERVES
                                                                    [(lam WS_NEW_SC_SUPPLY_uw_171
                                                                    [(lam WS_NEW_RC_SUPPLY
                                                                    [(lam WS_EXPECTED_RC_uw_181
                                                                    [(lam WS_NEW_LIABILITIES
                                                                    [(lam WS_RATIO_LHS
                                                                    [(lam WS_RATIO_MAX_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_RATIO_MAX_RHS
                                                                    WS_RATIO_LHS]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_386
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_386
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
                                                                    [(lam pair_424
                                                                    [(lam txfields_418
                                                                    [(lam tl_419
                                                                    [(lam tl_420
                                                                    [(lam ash_outs_d_388
                                                                    [(lam ash_outs_l_389
                                                                    [(lam ash_out_390
                                                                    [(lam pair_413
                                                                    [(lam ash_out_fields_391
                                                                    [(lam ash_addr_392
                                                                    [(lam ash_addr_pair_393
                                                                    [(lam ash_addr_fields_394
                                                                    [(lam ash_pc_395
                                                                    [(lam ash_pc_pair_396
                                                                    [(lam ash_pc_tag_397
                                                                    [(lam ash_is_script_400
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_400
                                                                    (delay
                                                                    [(lam ash_pc_fields_398
                                                                    [(lam ash_hash_399
                                                                    [(lam ash_hash_eq_401
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_401
                                                                    (delay
                                                                    [(lam adatum_f_446
                                                                    [(lam adatum_f_447
                                                                    [(lam adatum_f_448
                                                                    [(lam adatum_nil_435
                                                                    [(lam adatum_l_451
                                                                    [(lam adatum_l_452
                                                                    [(lam adatum_l_453
                                                                    [(lam adatum_l_454
                                                                    [(lam adatum_l_455
                                                                    [(lam adatum_l_456
                                                                    [(lam adatum_l_457
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_exp_438
                                                                    [(lam pair_480
                                                                    [(lam txfields_474
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outputs_d_427
                                                                    [(lam outputs_l_428
                                                                    [(lam txout_429
                                                                    [(lam pair_469
                                                                    [(lam outfields_430
                                                                    [(lam tl_464
                                                                    [(lam tl_465
                                                                    [(lam outdatum_431
                                                                    [(lam dpair_432
                                                                    [(lam dfields_433
                                                                    [(lam adatum_434
                                                                    [(lam eq_439
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_439
                                                                    (delay
                                                                    [(lam WS_ACTUAL_LOV
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_601
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_LOV
                                                                    WS_NEW_RESERVES]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SC_MINT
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
                                                                    WS_ACTUAL_SC_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_RC_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_709
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_709
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_RC_MINT
                                                                    WS_EXPECTED_RC_uw_181]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_672
                                                                    [(lam lookup_fn_692
                                                                    [lookup_fn_692
                                                                    voa_outer_p_672])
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
                                                                    (lam lookup_lst_693
                                                                    [(lam lookup_empty_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_694
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_695
                                                                    [(lam lookup_key_696
                                                                    [(lam lookup_match_697
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_697
                                                                    (delay
                                                                    [(lam voa_inner_m_673
                                                                    [(lam voa_inner_p_674
                                                                    [(lam lookup_fn_678
                                                                    [lookup_fn_678
                                                                    voa_inner_p_674])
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
                                                                    (lam lookup_lst_679
                                                                    [(lam lookup_empty_680
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_680
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_681
                                                                    [(lam lookup_key_682
                                                                    [(lam lookup_match_683
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_683
                                                                    (delay
                                                                    [(lam voa_amount_d_675
                                                                    [(builtin unIData)
                                                                    voa_amount_d_675])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_681]])
                                                                    (delay
                                                                    [(lam lookup_tail_684
                                                                    [lookup_self
                                                                    lookup_tail_684])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_679]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_682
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_679]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_679]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_673]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_695]])
                                                                    (delay
                                                                    [(lam lookup_tail_698
                                                                    [lookup_self
                                                                    lookup_tail_698])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_693]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_696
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
                                                                    lookup_head_p_695]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_693]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_693]]))]])
                                                                    [(lam pair_669
                                                                    [(lam txfields_659
                                                                    [(lam tl_660
                                                                    [(lam tl_661
                                                                    [(lam tl_662
                                                                    [(lam tl_663
                                                                    [(lam vom_mint_d_656
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_656])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_663]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_662]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_661]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_660]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_659]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_669]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_618
                                                                    [(lam lookup_fn_638
                                                                    [lookup_fn_638
                                                                    voa_outer_p_618])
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
                                                                    (lam lookup_lst_639
                                                                    [(lam lookup_empty_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_640
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_641
                                                                    [(lam lookup_key_642
                                                                    [(lam lookup_match_643
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_643
                                                                    (delay
                                                                    [(lam voa_inner_m_619
                                                                    [(lam voa_inner_p_620
                                                                    [(lam lookup_fn_624
                                                                    [lookup_fn_624
                                                                    voa_inner_p_620])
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
                                                                    (lam lookup_lst_625
                                                                    [(lam lookup_empty_626
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_626
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_627
                                                                    [(lam lookup_key_628
                                                                    [(lam lookup_match_629
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_629
                                                                    (delay
                                                                    [(lam voa_amount_d_621
                                                                    [(builtin unIData)
                                                                    voa_amount_d_621])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_627]])
                                                                    (delay
                                                                    [(lam lookup_tail_630
                                                                    [lookup_self
                                                                    lookup_tail_630])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_625]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_628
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
                                                                    lookup_head_p_627]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_625]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_625]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_619]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_641]])
                                                                    (delay
                                                                    [(lam lookup_tail_644
                                                                    [lookup_self
                                                                    lookup_tail_644])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_639]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_642
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_641]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_639]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_639]]))]])
                                                                    [(lam pair_615
                                                                    [(lam txfields_605
                                                                    [(lam tl_606
                                                                    [(lam tl_607
                                                                    [(lam tl_608
                                                                    [(lam tl_609
                                                                    [(lam vom_mint_d_602
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_602])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_609]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_608]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_607]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_606]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_605]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_615]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_510
                                                                    [(lam sov_name_b_511
                                                                    [(lam pair_594
                                                                    [(lam txfields_588
                                                                    [(lam tl_589
                                                                    [(lam tl_590
                                                                    [(lam sov_outs_d_502
                                                                    [(lam sov_outs_l_503
                                                                    [(lam sov_walker_504
                                                                    [sov_walker_504
                                                                    sov_outs_l_503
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
                                                                    (lam sov_self_505
                                                                    (lam sov_lst_506
                                                                    (lam sov_acc_507
                                                                    [(lam sov_empty_526
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_526
                                                                    (delay
                                                                    sov_acc_507)
                                                                    (delay
                                                                    [(lam sov_head_512
                                                                    [(lam pair_583
                                                                    [(lam sov_toflds_513
                                                                    [(lam sov_addr_514
                                                                    [(lam pair_579
                                                                    [(lam sov_aflds_515
                                                                    [(lam sov_cred_516
                                                                    [(lam sov_cpair_517
                                                                    [(lam sov_ctag_518
                                                                    [(lam sov_isscr_527
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_527
                                                                    (delay
                                                                    [(lam sov_cflds_519
                                                                    [(lam sov_ahash_520
                                                                    [(lam sov_hashe_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_528
                                                                    (delay
                                                                    [(lam tl_569
                                                                    [(lam sov_val_521
                                                                    [(lam sov_outer_522
                                                                    [(lam sov_amt_523
                                                                    [(lam sov_acc1_524
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc1_524])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_507
                                                                    sov_amt_523]])
                                                                    [(lam lookup_fn_555
                                                                    [lookup_fn_555
                                                                    sov_outer_522])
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
                                                                    (lam lookup_lst_556
                                                                    [(lam lookup_empty_557
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_557
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_558
                                                                    [(lam lookup_key_559
                                                                    [(lam lookup_match_560
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_560
                                                                    (delay
                                                                    [(lam voa_inner_m_536
                                                                    [(lam voa_inner_p_537
                                                                    [(lam lookup_fn_541
                                                                    [lookup_fn_541
                                                                    voa_inner_p_537])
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
                                                                    (lam lookup_lst_542
                                                                    [(lam lookup_empty_543
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_543
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_544
                                                                    [(lam lookup_key_545
                                                                    [(lam lookup_match_546
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_546
                                                                    (delay
                                                                    [(lam voa_amount_d_538
                                                                    [(builtin unIData)
                                                                    voa_amount_d_538])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_544]])
                                                                    (delay
                                                                    [(lam lookup_tail_547
                                                                    [lookup_self
                                                                    lookup_tail_547])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_542]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_545
                                                                    sov_name_b_511]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_544]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_542]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_542]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_536]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_558]])
                                                                    (delay
                                                                    [(lam lookup_tail_561
                                                                    [lookup_self
                                                                    lookup_tail_561])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_556]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_559
                                                                    sov_policy_b_510]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_556]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_556]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_569]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_513]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_520
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_519]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_517]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_518
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_517]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_516]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_515]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_579]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_514]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_513]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_583]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_512]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_506]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_506]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_590]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_589]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_588]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_434
                                                                    adatum_exp_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_433]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_432]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_431]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_464]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_430]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_469]])
                                                                    [(builtin unConstrData)
                                                                    txout_429]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_428]])
                                                                    [(builtin unListData)
                                                                    outputs_d_427]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_474]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_459]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_457]])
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
                                                                    adatum_l_456]])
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
                                                                    adatum_l_455]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_446
                                                                    adatum_l_454]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_447
                                                                    adatum_l_453]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_448
                                                                    adatum_l_452]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]
                                                                    adatum_l_451]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]
                                                                    adatum_nil_435]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RC_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SC_SUPPLY_uw_171]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVES]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_399
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_398]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_396]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_397
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_396]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_394]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_393]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_392]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_391]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_390]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_389]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_388]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_419]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_418]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_379
                                                                    [(lam txfields_373
                                                                    [(lam tl_374
                                                                    [(lam tl_375
                                                                    [(lam cto_outs_d_328
                                                                    [(lam cto_outs_l_329
                                                                    [(lam cto_walker_330
                                                                    [cto_walker_330
                                                                    cto_outs_l_329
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
                                                                    (lam cto_self_331
                                                                    (lam cto_lst_332
                                                                    (lam cto_acc_333
                                                                    [(lam cto_empty_347
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_347
                                                                    (delay
                                                                    cto_acc_333)
                                                                    (delay
                                                                    [(lam cto_head_336
                                                                    [(lam pair_368
                                                                    [(lam cto_toflds_337
                                                                    [(lam cto_addr_338
                                                                    [(lam pair_364
                                                                    [(lam cto_aflds_339
                                                                    [(lam cto_cred_340
                                                                    [(lam cto_cpair_341
                                                                    [(lam cto_ctag_342
                                                                    [(lam cto_isscr_348
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_348
                                                                    (delay
                                                                    [(lam cto_cflds_343
                                                                    [(lam cto_hash_344
                                                                    [(lam cto_hashe_349
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_349
                                                                    (delay
                                                                    [(lam cto_acc1_345
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc1_345])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_333
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_344
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_343]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_341]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_342
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_341]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_340]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_339]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_364]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_337]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_368]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_336]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_332]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_332]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_328]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(lam y_195_int_197
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_LIABILITIES
                                                                    y_195_int_197])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]]]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_RESERVES
                                                                    (con integer 10000)]])
                                                                    [(lam y_185_int_187
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_SC_SUPPLY_uw_171
                                                                    y_185_int_187])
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
                                                                    [(lam x_174_int_177
                                                                    [(lam y_175_int_178
                                                                    [(builtin addInteger)
                                                                    x_174_int_177
                                                                    y_175_int_178])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]])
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
                                                                    [(lam x_164_int_167
                                                                    [(lam y_165_int_168
                                                                    [(builtin addInteger)
                                                                    x_164_int_167
                                                                    y_165_int_168])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]])]))
                                                                    [(lam x_153_int_156
                                                                    [(builtin multiplyInteger)
                                                                    x_153_int_156
                                                                    WS_EQUITY])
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
                                                                    [(lam x_145_int_148
                                                                    [(lam y_146_int_149
                                                                    [(builtin multiplyInteger)
                                                                    x_145_int_148
                                                                    y_146_int_149])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]])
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
                                                                    [(lam cc_unwrapped_311
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_311
                                                                    (con integer 3)])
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
                                                                    [(lam x_203_int_207
                                                                    [(lam gt_result_208
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_208
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_203_int_207]])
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
                                                                    [(lam x_210_int_214
                                                                    [(lam y_211_int_215
                                                                    [(builtin lessThanInteger)
                                                                    y_211_int_215
                                                                    x_210_int_214])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]])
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
                                                                    [(lam gt_result_222
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_222
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_EQUITY]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_CROSS_LHS
                                                                    [(lam WS_CROSS_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_241
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_241
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_CROSS_LHS
                                                                    WS_CROSS_RHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_242_int_246
                                                                    [(lam y_243_int_247
                                                                    [(builtin lessThanInteger)
                                                                    y_243_int_247
                                                                    x_242_int_246])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_RESERVES
                                                                    [(lam WS_NEW_SC_SUPPLY_uw_258
                                                                    [(lam WS_NEW_RC_SUPPLY
                                                                    [(lam WS_EXPECTED_RC
                                                                    [(lam WS_NEW_LIABILITIES
                                                                    [(lam WS_RATIO_LHS
                                                                    [(lam WS_RATIO_MIN_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_RATIO_LHS
                                                                    WS_RATIO_MIN_RHS]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_386
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_386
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
                                                                    [(lam pair_424
                                                                    [(lam txfields_418
                                                                    [(lam tl_419
                                                                    [(lam tl_420
                                                                    [(lam ash_outs_d_388
                                                                    [(lam ash_outs_l_389
                                                                    [(lam ash_out_390
                                                                    [(lam pair_413
                                                                    [(lam ash_out_fields_391
                                                                    [(lam ash_addr_392
                                                                    [(lam ash_addr_pair_393
                                                                    [(lam ash_addr_fields_394
                                                                    [(lam ash_pc_395
                                                                    [(lam ash_pc_pair_396
                                                                    [(lam ash_pc_tag_397
                                                                    [(lam ash_is_script_400
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_400
                                                                    (delay
                                                                    [(lam ash_pc_fields_398
                                                                    [(lam ash_hash_399
                                                                    [(lam ash_hash_eq_401
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_401
                                                                    (delay
                                                                    [(lam adatum_f_446
                                                                    [(lam adatum_f_447
                                                                    [(lam adatum_f_448
                                                                    [(lam adatum_nil_435
                                                                    [(lam adatum_l_451
                                                                    [(lam adatum_l_452
                                                                    [(lam adatum_l_453
                                                                    [(lam adatum_l_454
                                                                    [(lam adatum_l_455
                                                                    [(lam adatum_l_456
                                                                    [(lam adatum_l_457
                                                                    [(lam adatum_l_458
                                                                    [(lam adatum_l_459
                                                                    [(lam adatum_l_460
                                                                    [(lam adatum_exp_438
                                                                    [(lam pair_480
                                                                    [(lam txfields_474
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outputs_d_427
                                                                    [(lam outputs_l_428
                                                                    [(lam txout_429
                                                                    [(lam pair_469
                                                                    [(lam outfields_430
                                                                    [(lam tl_464
                                                                    [(lam tl_465
                                                                    [(lam outdatum_431
                                                                    [(lam dpair_432
                                                                    [(lam dfields_433
                                                                    [(lam adatum_434
                                                                    [(lam eq_439
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_439
                                                                    (delay
                                                                    [(lam WS_ACTUAL_LOV
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_601
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_LOV
                                                                    WS_NEW_RESERVES]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SC_MINT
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
                                                                    WS_ACTUAL_SC_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_RC_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_709
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_709
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_RC_MINT
                                                                    WS_EXPECTED_RC]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_672
                                                                    [(lam lookup_fn_692
                                                                    [lookup_fn_692
                                                                    voa_outer_p_672])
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
                                                                    (lam lookup_lst_693
                                                                    [(lam lookup_empty_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_694
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_695
                                                                    [(lam lookup_key_696
                                                                    [(lam lookup_match_697
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_697
                                                                    (delay
                                                                    [(lam voa_inner_m_673
                                                                    [(lam voa_inner_p_674
                                                                    [(lam lookup_fn_678
                                                                    [lookup_fn_678
                                                                    voa_inner_p_674])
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
                                                                    (lam lookup_lst_679
                                                                    [(lam lookup_empty_680
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_680
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_681
                                                                    [(lam lookup_key_682
                                                                    [(lam lookup_match_683
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_683
                                                                    (delay
                                                                    [(lam voa_amount_d_675
                                                                    [(builtin unIData)
                                                                    voa_amount_d_675])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_681]])
                                                                    (delay
                                                                    [(lam lookup_tail_684
                                                                    [lookup_self
                                                                    lookup_tail_684])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_679]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_682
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_679]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_679]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_673]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_695]])
                                                                    (delay
                                                                    [(lam lookup_tail_698
                                                                    [lookup_self
                                                                    lookup_tail_698])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_693]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_696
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
                                                                    lookup_head_p_695]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_693]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_693]]))]])
                                                                    [(lam pair_669
                                                                    [(lam txfields_659
                                                                    [(lam tl_660
                                                                    [(lam tl_661
                                                                    [(lam tl_662
                                                                    [(lam tl_663
                                                                    [(lam vom_mint_d_656
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_656])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_663]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_662]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_661]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_660]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_659]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_669]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_618
                                                                    [(lam lookup_fn_638
                                                                    [lookup_fn_638
                                                                    voa_outer_p_618])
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
                                                                    (lam lookup_lst_639
                                                                    [(lam lookup_empty_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_640
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_641
                                                                    [(lam lookup_key_642
                                                                    [(lam lookup_match_643
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_643
                                                                    (delay
                                                                    [(lam voa_inner_m_619
                                                                    [(lam voa_inner_p_620
                                                                    [(lam lookup_fn_624
                                                                    [lookup_fn_624
                                                                    voa_inner_p_620])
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
                                                                    (lam lookup_lst_625
                                                                    [(lam lookup_empty_626
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_626
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_627
                                                                    [(lam lookup_key_628
                                                                    [(lam lookup_match_629
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_629
                                                                    (delay
                                                                    [(lam voa_amount_d_621
                                                                    [(builtin unIData)
                                                                    voa_amount_d_621])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_627]])
                                                                    (delay
                                                                    [(lam lookup_tail_630
                                                                    [lookup_self
                                                                    lookup_tail_630])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_625]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_628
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
                                                                    lookup_head_p_627]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_625]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_625]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_619]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_641]])
                                                                    (delay
                                                                    [(lam lookup_tail_644
                                                                    [lookup_self
                                                                    lookup_tail_644])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_639]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_642
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_641]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_639]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_639]]))]])
                                                                    [(lam pair_615
                                                                    [(lam txfields_605
                                                                    [(lam tl_606
                                                                    [(lam tl_607
                                                                    [(lam tl_608
                                                                    [(lam tl_609
                                                                    [(lam vom_mint_d_602
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_602])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_609]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_608]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_607]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_606]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_605]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_615]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_510
                                                                    [(lam sov_name_b_511
                                                                    [(lam pair_594
                                                                    [(lam txfields_588
                                                                    [(lam tl_589
                                                                    [(lam tl_590
                                                                    [(lam sov_outs_d_502
                                                                    [(lam sov_outs_l_503
                                                                    [(lam sov_walker_504
                                                                    [sov_walker_504
                                                                    sov_outs_l_503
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
                                                                    (lam sov_self_505
                                                                    (lam sov_lst_506
                                                                    (lam sov_acc_507
                                                                    [(lam sov_empty_526
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_526
                                                                    (delay
                                                                    sov_acc_507)
                                                                    (delay
                                                                    [(lam sov_head_512
                                                                    [(lam pair_583
                                                                    [(lam sov_toflds_513
                                                                    [(lam sov_addr_514
                                                                    [(lam pair_579
                                                                    [(lam sov_aflds_515
                                                                    [(lam sov_cred_516
                                                                    [(lam sov_cpair_517
                                                                    [(lam sov_ctag_518
                                                                    [(lam sov_isscr_527
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_527
                                                                    (delay
                                                                    [(lam sov_cflds_519
                                                                    [(lam sov_ahash_520
                                                                    [(lam sov_hashe_528
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_528
                                                                    (delay
                                                                    [(lam tl_569
                                                                    [(lam sov_val_521
                                                                    [(lam sov_outer_522
                                                                    [(lam sov_amt_523
                                                                    [(lam sov_acc1_524
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc1_524])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_507
                                                                    sov_amt_523]])
                                                                    [(lam lookup_fn_555
                                                                    [lookup_fn_555
                                                                    sov_outer_522])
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
                                                                    (lam lookup_lst_556
                                                                    [(lam lookup_empty_557
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_557
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_558
                                                                    [(lam lookup_key_559
                                                                    [(lam lookup_match_560
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_560
                                                                    (delay
                                                                    [(lam voa_inner_m_536
                                                                    [(lam voa_inner_p_537
                                                                    [(lam lookup_fn_541
                                                                    [lookup_fn_541
                                                                    voa_inner_p_537])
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
                                                                    (lam lookup_lst_542
                                                                    [(lam lookup_empty_543
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_543
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_544
                                                                    [(lam lookup_key_545
                                                                    [(lam lookup_match_546
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_546
                                                                    (delay
                                                                    [(lam voa_amount_d_538
                                                                    [(builtin unIData)
                                                                    voa_amount_d_538])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_544]])
                                                                    (delay
                                                                    [(lam lookup_tail_547
                                                                    [lookup_self
                                                                    lookup_tail_547])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_542]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_545
                                                                    sov_name_b_511]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_544]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_542]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_542]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_536]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_558]])
                                                                    (delay
                                                                    [(lam lookup_tail_561
                                                                    [lookup_self
                                                                    lookup_tail_561])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_556]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_559
                                                                    sov_policy_b_510]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_556]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_556]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_569]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_513]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_520
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_519]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_517]])
                                                                    (delay
                                                                    [(lam sov_tail_525
                                                                    [sov_self_505
                                                                    sov_tail_525
                                                                    sov_acc_507])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_506]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_518
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_517]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_516]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_515]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_579]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_514]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_513]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_583]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_512]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_506]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_506]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_590]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_589]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_588]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_434
                                                                    adatum_exp_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_433]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_432]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_431]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_464]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_430]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_469]])
                                                                    [(builtin unConstrData)
                                                                    txout_429]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_428]])
                                                                    [(builtin unListData)
                                                                    outputs_d_427]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_474]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_460]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_459]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_457]])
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
                                                                    adatum_l_456]])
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
                                                                    adatum_l_455]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_446
                                                                    adatum_l_454]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_447
                                                                    adatum_l_453]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_448
                                                                    adatum_l_452]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]
                                                                    adatum_l_451]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]
                                                                    adatum_nil_435]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RC_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SC_SUPPLY_uw_258]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVES]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_399
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_398]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_396]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_397
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_396]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_395]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_394]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_393]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_392]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_391]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_390]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_389]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_388]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_419]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_418]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_379
                                                                    [(lam txfields_373
                                                                    [(lam tl_374
                                                                    [(lam tl_375
                                                                    [(lam cto_outs_d_328
                                                                    [(lam cto_outs_l_329
                                                                    [(lam cto_walker_330
                                                                    [cto_walker_330
                                                                    cto_outs_l_329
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
                                                                    (lam cto_self_331
                                                                    (lam cto_lst_332
                                                                    (lam cto_acc_333
                                                                    [(lam cto_empty_347
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_347
                                                                    (delay
                                                                    cto_acc_333)
                                                                    (delay
                                                                    [(lam cto_head_336
                                                                    [(lam pair_368
                                                                    [(lam cto_toflds_337
                                                                    [(lam cto_addr_338
                                                                    [(lam pair_364
                                                                    [(lam cto_aflds_339
                                                                    [(lam cto_cred_340
                                                                    [(lam cto_cpair_341
                                                                    [(lam cto_ctag_342
                                                                    [(lam cto_isscr_348
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_348
                                                                    (delay
                                                                    [(lam cto_cflds_343
                                                                    [(lam cto_hash_344
                                                                    [(lam cto_hashe_349
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_349
                                                                    (delay
                                                                    [(lam cto_acc1_345
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc1_345])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_333
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_344
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_343]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_341]])
                                                                    (delay
                                                                    [(lam cto_tail_346
                                                                    [cto_self_331
                                                                    cto_tail_346
                                                                    cto_acc_333])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_332]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_342
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_341]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_340]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_339]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_364]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_338]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_337]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_368]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_336]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_332]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_332]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_328]])
                                                                    [(force
                                                                    (builtin headList))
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
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(lam y_286_int_288
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_LIABILITIES
                                                                    y_286_int_288])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_RESERVES
                                                                    (con integer 10000)]])
                                                                    [(lam y_276_int_278
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_SC_SUPPLY_uw_258
                                                                    y_276_int_278])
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
                                                                    [(lam y_270_int_272
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_270_int_272])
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
                                                                    [(lam x_261_int_264
                                                                    [(lam y_262_int_265
                                                                    [(builtin subtractInteger)
                                                                    x_261_int_264
                                                                    y_262_int_265])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]])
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
                                                                    [(lam x_251_int_254
                                                                    [(lam y_252_int_255
                                                                    [(builtin subtractInteger)
                                                                    x_251_int_254
                                                                    y_252_int_255])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]])]))]))
                                                                    [(lam x_232_int_235
                                                                    [(builtin multiplyInteger)
                                                                    x_232_int_235
                                                                    WS_EQUITY])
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
                                                                    [(lam x_224_int_227
                                                                    [(lam y_225_int_228
                                                                    [(builtin multiplyInteger)
                                                                    x_224_int_227
                                                                    y_225_int_228])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]])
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
                                                                    (error))]))]))]))]))
                                                    [(lam x_303_int_306
                                                       [(builtin subtractInteger)
                                                         x_303_int_306
                                                         WS_LIABILITIES])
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
                                                 [(lam x_295_int_298
                                                    [(lam y_296_int_299
                                                       [(builtin multiplyInteger)
                                                         x_295_int_298
                                                         y_296_int_299])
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
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababababababcdeffe)]])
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