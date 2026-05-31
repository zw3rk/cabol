(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam MARKET_CONTEXT
           [(lam v3_ctx_tail1
              [(lam MARKET_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam MARKET_DATUM
                                            [(lam MARKET_SCRIPT
                                               [(lam ORACLE_SCRIPT
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_372
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_372
                                                           (con integer 0)])
                                                        [(builtin unIData)
                                                          [(force
                                                             (builtin headList))
                                                            [(force
                                                               (force
                                                                 (builtin sndPair)))
                                                              [(builtin unConstrData)
                                                                MARKET_REDEEMER]]]]]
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
                                                                    MARKET_REDEEMER]]]]]]
                                                            (delay (error))
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam x_8_int_12
                                                                    [(lam eq_result_13
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_13
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_8_int_12
                                                                    (con integer 0)]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam WS_NEW_COLLATERAL
                                                                    [(lam WS_NEW_YES
                                                                    [(lam WS_NEW_NO
                                                                    [(lam WS_NEW_OUTCOME_uw_39
                                                                    [(lam WS_EXPECTED_YES_uw_41
                                                                    [(lam WS_EXPECTED_NO_uw_43
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_432
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_432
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
                                                                    [(lam pair_470
                                                                    [(lam txfields_464
                                                                    [(lam tl_465
                                                                    [(lam tl_466
                                                                    [(lam ash_outs_d_434
                                                                    [(lam ash_outs_l_435
                                                                    [(lam ash_out_436
                                                                    [(lam pair_459
                                                                    [(lam ash_out_fields_437
                                                                    [(lam ash_addr_438
                                                                    [(lam ash_addr_pair_439
                                                                    [(lam ash_addr_fields_440
                                                                    [(lam ash_pc_441
                                                                    [(lam ash_pc_pair_442
                                                                    [(lam ash_pc_tag_443
                                                                    [(lam ash_is_script_446
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_446
                                                                    (delay
                                                                    [(lam ash_pc_fields_444
                                                                    [(lam ash_hash_445
                                                                    [(lam ash_hash_eq_447
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_447
                                                                    (delay
                                                                    [(lam adatum_f_490
                                                                    [(lam adatum_f_491
                                                                    [(lam adatum_f_492
                                                                    [(lam adatum_f_495
                                                                    [(lam adatum_nil_481
                                                                    [(lam adatum_l_496
                                                                    [(lam adatum_l_497
                                                                    [(lam adatum_l_498
                                                                    [(lam adatum_l_499
                                                                    [(lam adatum_l_500
                                                                    [(lam adatum_l_501
                                                                    [(lam adatum_l_502
                                                                    [(lam adatum_l_503
                                                                    [(lam adatum_l_504
                                                                    [(lam adatum_exp_484
                                                                    [(lam pair_524
                                                                    [(lam txfields_518
                                                                    [(lam tl_519
                                                                    [(lam tl_520
                                                                    [(lam outputs_d_473
                                                                    [(lam outputs_l_474
                                                                    [(lam txout_475
                                                                    [(lam pair_513
                                                                    [(lam outfields_476
                                                                    [(lam tl_508
                                                                    [(lam tl_509
                                                                    [(lam outdatum_477
                                                                    [(lam dpair_478
                                                                    [(lam dfields_479
                                                                    [(lam adatum_480
                                                                    [(lam eq_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_485
                                                                    (delay
                                                                    [(lam WS_LOV_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_645
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_645
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LOV_AT_OUT
                                                                    WS_NEW_COLLATERAL]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_YES
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_699
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_699
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_YES
                                                                    WS_EXPECTED_YES_uw_41]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_NO
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_753
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_753
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_NO
                                                                    WS_EXPECTED_NO_uw_43]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_716
                                                                    [(lam lookup_fn_736
                                                                    [lookup_fn_736
                                                                    voa_outer_p_716])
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
                                                                    (lam lookup_lst_737
                                                                    [(lam lookup_empty_738
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_738
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_739
                                                                    [(lam lookup_key_740
                                                                    [(lam lookup_match_741
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_741
                                                                    (delay
                                                                    [(lam voa_inner_m_717
                                                                    [(lam voa_inner_p_718
                                                                    [(lam lookup_fn_722
                                                                    [lookup_fn_722
                                                                    voa_inner_p_718])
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
                                                                    (lam lookup_lst_723
                                                                    [(lam lookup_empty_724
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_724
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_725
                                                                    [(lam lookup_key_726
                                                                    [(lam lookup_match_727
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_727
                                                                    (delay
                                                                    [(lam voa_amount_d_719
                                                                    [(builtin unIData)
                                                                    voa_amount_d_719])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_725]])
                                                                    (delay
                                                                    [(lam lookup_tail_728
                                                                    [lookup_self
                                                                    lookup_tail_728])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_723]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_726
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
                                                                    MARKET_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_725]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_723]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_723]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_717]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_739]])
                                                                    (delay
                                                                    [(lam lookup_tail_742
                                                                    [lookup_self
                                                                    lookup_tail_742])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_737]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_740
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_739]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_737]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_737]]))]])
                                                                    [(lam pair_713
                                                                    [(lam txfields_703
                                                                    [(lam tl_704
                                                                    [(lam tl_705
                                                                    [(lam tl_706
                                                                    [(lam tl_707
                                                                    [(lam vom_mint_d_700
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_700])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_707]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_706]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_705]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_704]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_703]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_713]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_662
                                                                    [(lam lookup_fn_682
                                                                    [lookup_fn_682
                                                                    voa_outer_p_662])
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
                                                                    (lam lookup_lst_683
                                                                    [(lam lookup_empty_684
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_684
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_685
                                                                    [(lam lookup_key_686
                                                                    [(lam lookup_match_687
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_687
                                                                    (delay
                                                                    [(lam voa_inner_m_663
                                                                    [(lam voa_inner_p_664
                                                                    [(lam lookup_fn_668
                                                                    [lookup_fn_668
                                                                    voa_inner_p_664])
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
                                                                    (lam lookup_lst_669
                                                                    [(lam lookup_empty_670
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_670
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_671
                                                                    [(lam lookup_key_672
                                                                    [(lam lookup_match_673
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_673
                                                                    (delay
                                                                    [(lam voa_amount_d_665
                                                                    [(builtin unIData)
                                                                    voa_amount_d_665])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_671]])
                                                                    (delay
                                                                    [(lam lookup_tail_674
                                                                    [lookup_self
                                                                    lookup_tail_674])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_669]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_672
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_671]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_669]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_669]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_663]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_685]])
                                                                    (delay
                                                                    [(lam lookup_tail_688
                                                                    [lookup_self
                                                                    lookup_tail_688])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_683]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_686
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_685]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_683]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_683]]))]])
                                                                    [(lam pair_659
                                                                    [(lam txfields_649
                                                                    [(lam tl_650
                                                                    [(lam tl_651
                                                                    [(lam tl_652
                                                                    [(lam tl_653
                                                                    [(lam vom_mint_d_646
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_646])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_653]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_652]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_651]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_650]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_649]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_659]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_554
                                                                    [(lam sov_name_b_555
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam sov_outs_d_546
                                                                    [(lam sov_outs_l_547
                                                                    [(lam sov_walker_548
                                                                    [sov_walker_548
                                                                    sov_outs_l_547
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
                                                                    (lam sov_self_549
                                                                    (lam sov_lst_550
                                                                    (lam sov_acc_551
                                                                    [(lam sov_empty_570
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_570
                                                                    (delay
                                                                    sov_acc_551)
                                                                    (delay
                                                                    [(lam sov_head_556
                                                                    [(lam pair_627
                                                                    [(lam sov_toflds_557
                                                                    [(lam sov_addr_558
                                                                    [(lam pair_623
                                                                    [(lam sov_aflds_559
                                                                    [(lam sov_cred_560
                                                                    [(lam sov_cpair_561
                                                                    [(lam sov_ctag_562
                                                                    [(lam sov_isscr_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_571
                                                                    (delay
                                                                    [(lam sov_cflds_563
                                                                    [(lam sov_ahash_564
                                                                    [(lam sov_hashe_572
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_572
                                                                    (delay
                                                                    [(lam tl_613
                                                                    [(lam sov_val_565
                                                                    [(lam sov_outer_566
                                                                    [(lam sov_amt_567
                                                                    [(lam sov_acc1_568
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc1_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_551
                                                                    sov_amt_567]])
                                                                    [(lam lookup_fn_599
                                                                    [lookup_fn_599
                                                                    sov_outer_566])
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
                                                                    (lam lookup_lst_600
                                                                    [(lam lookup_empty_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_601
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_602
                                                                    [(lam lookup_key_603
                                                                    [(lam lookup_match_604
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_604
                                                                    (delay
                                                                    [(lam voa_inner_m_580
                                                                    [(lam voa_inner_p_581
                                                                    [(lam lookup_fn_585
                                                                    [lookup_fn_585
                                                                    voa_inner_p_581])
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
                                                                    (lam lookup_lst_586
                                                                    [(lam lookup_empty_587
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_587
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_588
                                                                    [(lam lookup_key_589
                                                                    [(lam lookup_match_590
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_590
                                                                    (delay
                                                                    [(lam voa_amount_d_582
                                                                    [(builtin unIData)
                                                                    voa_amount_d_582])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_588]])
                                                                    (delay
                                                                    [(lam lookup_tail_591
                                                                    [lookup_self
                                                                    lookup_tail_591])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_586]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_589
                                                                    sov_name_b_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_586]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_586]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_580]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_602]])
                                                                    (delay
                                                                    [(lam lookup_tail_605
                                                                    [lookup_self
                                                                    lookup_tail_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_600]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_603
                                                                    sov_policy_b_554]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_600]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_600]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_613]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_557]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_564
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_563]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_561]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_562
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_561]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_560]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_559]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_623]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_557]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_550]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_550]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_546]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_634]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_633]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_632]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_638]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_480
                                                                    adatum_exp_484]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_479]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_478]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_509]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_476]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_513]])
                                                                    [(builtin unConstrData)
                                                                    txout_475]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_474]])
                                                                    [(builtin unListData)
                                                                    outputs_d_473]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_520]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_519]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_524]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_504]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]
                                                                    adatum_l_503]])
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
                                                                    MARKET_DATUM]]]]
                                                                    adatum_l_502]])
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
                                                                    MARKET_DATUM]]]]]
                                                                    adatum_l_501]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_490
                                                                    adatum_l_500]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_491
                                                                    adatum_l_499]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_492
                                                                    adatum_l_498]])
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
                                                                    MARKET_DATUM]]]]]]]]]
                                                                    adatum_l_497]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]]]]]]
                                                                    adatum_l_496]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_495
                                                                    adatum_nil_481]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_OUTCOME_uw_39]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NO]])
                                                                    [(builtin iData)
                                                                    WS_NEW_YES]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_445
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_442]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_443
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_442]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_439]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_437]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_459]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_436]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_435]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_434]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_466]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_464]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_470]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])]))
                                                                    [(lam pair_425
                                                                    [(lam txfields_419
                                                                    [(lam tl_420
                                                                    [(lam tl_421
                                                                    [(lam cto_outs_d_374
                                                                    [(lam cto_outs_l_375
                                                                    [(lam cto_walker_376
                                                                    [cto_walker_376
                                                                    cto_outs_l_375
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
                                                                    (lam cto_self_377
                                                                    (lam cto_lst_378
                                                                    (lam cto_acc_379
                                                                    [(lam cto_empty_393
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_393
                                                                    (delay
                                                                    cto_acc_379)
                                                                    (delay
                                                                    [(lam cto_head_382
                                                                    [(lam pair_414
                                                                    [(lam cto_toflds_383
                                                                    [(lam cto_addr_384
                                                                    [(lam pair_410
                                                                    [(lam cto_aflds_385
                                                                    [(lam cto_cred_386
                                                                    [(lam cto_cpair_387
                                                                    [(lam cto_ctag_388
                                                                    [(lam cto_isscr_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_394
                                                                    (delay
                                                                    [(lam cto_cflds_389
                                                                    [(lam cto_hash_390
                                                                    [(lam cto_hashe_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_395
                                                                    (delay
                                                                    [(lam cto_acc1_391
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc1_391])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_379
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_390
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_387]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_388
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_387]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_386]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_385]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_378]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_378]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_421]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_419]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_425]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]])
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
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]])
                                                                    [(lam x_16_int_19
                                                                    [(lam y_17_int_20
                                                                    [(builtin addInteger)
                                                                    x_16_int_19
                                                                    y_17_int_20])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]])]))]))
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_367
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_367
                                                                 (con integer 1)])
                                                              [(builtin unIData)
                                                                [(force
                                                                   (builtin headList))
                                                                  [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam x_45_int_49
                                                                    [(lam gt_result_50
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_50
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_45_int_49]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_52_int_56
                                                                    [(lam y_53_int_57
                                                                    [(builtin lessThanInteger)
                                                                    y_53_int_57
                                                                    x_52_int_56])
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
                                                                    MARKET_DATUM]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_60_int_64
                                                                    [(lam y_61_int_65
                                                                    [(builtin lessThanInteger)
                                                                    y_61_int_65
                                                                    x_60_int_64])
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
                                                                    MARKET_DATUM]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL
                                                                    [(lam WS_NEW_YES
                                                                    [(lam WS_NEW_NO
                                                                    [(lam WS_NEW_OUTCOME_uw_92
                                                                    [(lam WS_EXPECTED_YES
                                                                    [(lam WS_EXPECTED_NO
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_432
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_432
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
                                                                    [(lam pair_470
                                                                    [(lam txfields_464
                                                                    [(lam tl_465
                                                                    [(lam tl_466
                                                                    [(lam ash_outs_d_434
                                                                    [(lam ash_outs_l_435
                                                                    [(lam ash_out_436
                                                                    [(lam pair_459
                                                                    [(lam ash_out_fields_437
                                                                    [(lam ash_addr_438
                                                                    [(lam ash_addr_pair_439
                                                                    [(lam ash_addr_fields_440
                                                                    [(lam ash_pc_441
                                                                    [(lam ash_pc_pair_442
                                                                    [(lam ash_pc_tag_443
                                                                    [(lam ash_is_script_446
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_446
                                                                    (delay
                                                                    [(lam ash_pc_fields_444
                                                                    [(lam ash_hash_445
                                                                    [(lam ash_hash_eq_447
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_447
                                                                    (delay
                                                                    [(lam adatum_f_490
                                                                    [(lam adatum_f_491
                                                                    [(lam adatum_f_492
                                                                    [(lam adatum_f_495
                                                                    [(lam adatum_nil_481
                                                                    [(lam adatum_l_496
                                                                    [(lam adatum_l_497
                                                                    [(lam adatum_l_498
                                                                    [(lam adatum_l_499
                                                                    [(lam adatum_l_500
                                                                    [(lam adatum_l_501
                                                                    [(lam adatum_l_502
                                                                    [(lam adatum_l_503
                                                                    [(lam adatum_l_504
                                                                    [(lam adatum_exp_484
                                                                    [(lam pair_524
                                                                    [(lam txfields_518
                                                                    [(lam tl_519
                                                                    [(lam tl_520
                                                                    [(lam outputs_d_473
                                                                    [(lam outputs_l_474
                                                                    [(lam txout_475
                                                                    [(lam pair_513
                                                                    [(lam outfields_476
                                                                    [(lam tl_508
                                                                    [(lam tl_509
                                                                    [(lam outdatum_477
                                                                    [(lam dpair_478
                                                                    [(lam dfields_479
                                                                    [(lam adatum_480
                                                                    [(lam eq_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_485
                                                                    (delay
                                                                    [(lam WS_LOV_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_645
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_645
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LOV_AT_OUT
                                                                    WS_NEW_COLLATERAL]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_YES
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_699
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_699
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_YES
                                                                    WS_EXPECTED_YES]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_NO
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_753
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_753
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_NO
                                                                    WS_EXPECTED_NO]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_716
                                                                    [(lam lookup_fn_736
                                                                    [lookup_fn_736
                                                                    voa_outer_p_716])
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
                                                                    (lam lookup_lst_737
                                                                    [(lam lookup_empty_738
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_738
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_739
                                                                    [(lam lookup_key_740
                                                                    [(lam lookup_match_741
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_741
                                                                    (delay
                                                                    [(lam voa_inner_m_717
                                                                    [(lam voa_inner_p_718
                                                                    [(lam lookup_fn_722
                                                                    [lookup_fn_722
                                                                    voa_inner_p_718])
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
                                                                    (lam lookup_lst_723
                                                                    [(lam lookup_empty_724
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_724
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_725
                                                                    [(lam lookup_key_726
                                                                    [(lam lookup_match_727
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_727
                                                                    (delay
                                                                    [(lam voa_amount_d_719
                                                                    [(builtin unIData)
                                                                    voa_amount_d_719])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_725]])
                                                                    (delay
                                                                    [(lam lookup_tail_728
                                                                    [lookup_self
                                                                    lookup_tail_728])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_723]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_726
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
                                                                    MARKET_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_725]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_723]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_723]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_717]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_739]])
                                                                    (delay
                                                                    [(lam lookup_tail_742
                                                                    [lookup_self
                                                                    lookup_tail_742])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_737]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_740
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_739]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_737]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_737]]))]])
                                                                    [(lam pair_713
                                                                    [(lam txfields_703
                                                                    [(lam tl_704
                                                                    [(lam tl_705
                                                                    [(lam tl_706
                                                                    [(lam tl_707
                                                                    [(lam vom_mint_d_700
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_700])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_707]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_706]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_705]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_704]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_703]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_713]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_662
                                                                    [(lam lookup_fn_682
                                                                    [lookup_fn_682
                                                                    voa_outer_p_662])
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
                                                                    (lam lookup_lst_683
                                                                    [(lam lookup_empty_684
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_684
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_685
                                                                    [(lam lookup_key_686
                                                                    [(lam lookup_match_687
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_687
                                                                    (delay
                                                                    [(lam voa_inner_m_663
                                                                    [(lam voa_inner_p_664
                                                                    [(lam lookup_fn_668
                                                                    [lookup_fn_668
                                                                    voa_inner_p_664])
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
                                                                    (lam lookup_lst_669
                                                                    [(lam lookup_empty_670
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_670
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_671
                                                                    [(lam lookup_key_672
                                                                    [(lam lookup_match_673
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_673
                                                                    (delay
                                                                    [(lam voa_amount_d_665
                                                                    [(builtin unIData)
                                                                    voa_amount_d_665])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_671]])
                                                                    (delay
                                                                    [(lam lookup_tail_674
                                                                    [lookup_self
                                                                    lookup_tail_674])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_669]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_672
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_671]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_669]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_669]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_663]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_685]])
                                                                    (delay
                                                                    [(lam lookup_tail_688
                                                                    [lookup_self
                                                                    lookup_tail_688])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_683]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_686
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_685]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_683]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_683]]))]])
                                                                    [(lam pair_659
                                                                    [(lam txfields_649
                                                                    [(lam tl_650
                                                                    [(lam tl_651
                                                                    [(lam tl_652
                                                                    [(lam tl_653
                                                                    [(lam vom_mint_d_646
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_646])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_653]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_652]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_651]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_650]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_649]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_659]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_554
                                                                    [(lam sov_name_b_555
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam sov_outs_d_546
                                                                    [(lam sov_outs_l_547
                                                                    [(lam sov_walker_548
                                                                    [sov_walker_548
                                                                    sov_outs_l_547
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
                                                                    (lam sov_self_549
                                                                    (lam sov_lst_550
                                                                    (lam sov_acc_551
                                                                    [(lam sov_empty_570
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_570
                                                                    (delay
                                                                    sov_acc_551)
                                                                    (delay
                                                                    [(lam sov_head_556
                                                                    [(lam pair_627
                                                                    [(lam sov_toflds_557
                                                                    [(lam sov_addr_558
                                                                    [(lam pair_623
                                                                    [(lam sov_aflds_559
                                                                    [(lam sov_cred_560
                                                                    [(lam sov_cpair_561
                                                                    [(lam sov_ctag_562
                                                                    [(lam sov_isscr_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_571
                                                                    (delay
                                                                    [(lam sov_cflds_563
                                                                    [(lam sov_ahash_564
                                                                    [(lam sov_hashe_572
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_572
                                                                    (delay
                                                                    [(lam tl_613
                                                                    [(lam sov_val_565
                                                                    [(lam sov_outer_566
                                                                    [(lam sov_amt_567
                                                                    [(lam sov_acc1_568
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc1_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_551
                                                                    sov_amt_567]])
                                                                    [(lam lookup_fn_599
                                                                    [lookup_fn_599
                                                                    sov_outer_566])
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
                                                                    (lam lookup_lst_600
                                                                    [(lam lookup_empty_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_601
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_602
                                                                    [(lam lookup_key_603
                                                                    [(lam lookup_match_604
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_604
                                                                    (delay
                                                                    [(lam voa_inner_m_580
                                                                    [(lam voa_inner_p_581
                                                                    [(lam lookup_fn_585
                                                                    [lookup_fn_585
                                                                    voa_inner_p_581])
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
                                                                    (lam lookup_lst_586
                                                                    [(lam lookup_empty_587
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_587
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_588
                                                                    [(lam lookup_key_589
                                                                    [(lam lookup_match_590
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_590
                                                                    (delay
                                                                    [(lam voa_amount_d_582
                                                                    [(builtin unIData)
                                                                    voa_amount_d_582])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_588]])
                                                                    (delay
                                                                    [(lam lookup_tail_591
                                                                    [lookup_self
                                                                    lookup_tail_591])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_586]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_589
                                                                    sov_name_b_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_586]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_586]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_580]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_602]])
                                                                    (delay
                                                                    [(lam lookup_tail_605
                                                                    [lookup_self
                                                                    lookup_tail_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_600]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_603
                                                                    sov_policy_b_554]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_600]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_600]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_613]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_557]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_564
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_563]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_561]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_562
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_561]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_560]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_559]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_623]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_557]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_550]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_550]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_546]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_634]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_633]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_632]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_638]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_480
                                                                    adatum_exp_484]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_479]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_478]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_509]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_476]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_513]])
                                                                    [(builtin unConstrData)
                                                                    txout_475]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_474]])
                                                                    [(builtin unListData)
                                                                    outputs_d_473]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_520]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_519]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_524]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_504]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]
                                                                    adatum_l_503]])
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
                                                                    MARKET_DATUM]]]]
                                                                    adatum_l_502]])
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
                                                                    MARKET_DATUM]]]]]
                                                                    adatum_l_501]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_490
                                                                    adatum_l_500]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_491
                                                                    adatum_l_499]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_492
                                                                    adatum_l_498]])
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
                                                                    MARKET_DATUM]]]]]]]]]
                                                                    adatum_l_497]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]]]]]]
                                                                    adatum_l_496]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_495
                                                                    adatum_nil_481]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_OUTCOME_uw_92]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NO]])
                                                                    [(builtin iData)
                                                                    WS_NEW_YES]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_445
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_442]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_443
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_442]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_439]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_437]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_459]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_436]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_435]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_434]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_466]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_464]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_470]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])]))
                                                                    [(lam pair_425
                                                                    [(lam txfields_419
                                                                    [(lam tl_420
                                                                    [(lam tl_421
                                                                    [(lam cto_outs_d_374
                                                                    [(lam cto_outs_l_375
                                                                    [(lam cto_walker_376
                                                                    [cto_walker_376
                                                                    cto_outs_l_375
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
                                                                    (lam cto_self_377
                                                                    (lam cto_lst_378
                                                                    (lam cto_acc_379
                                                                    [(lam cto_empty_393
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_393
                                                                    (delay
                                                                    cto_acc_379)
                                                                    (delay
                                                                    [(lam cto_head_382
                                                                    [(lam pair_414
                                                                    [(lam cto_toflds_383
                                                                    [(lam cto_addr_384
                                                                    [(lam pair_410
                                                                    [(lam cto_aflds_385
                                                                    [(lam cto_cred_386
                                                                    [(lam cto_cpair_387
                                                                    [(lam cto_ctag_388
                                                                    [(lam cto_isscr_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_394
                                                                    (delay
                                                                    [(lam cto_cflds_389
                                                                    [(lam cto_hash_390
                                                                    [(lam cto_hashe_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_395
                                                                    (delay
                                                                    [(lam cto_acc1_391
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc1_391])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_379
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_390
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_387]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_388
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_387]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_386]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_385]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_378]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_378]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_421]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_419]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_425]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])
                                                                    [(lam y_102_int_104
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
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
                                                                    MARKET_REDEEMER]]]]]]])
                                                                    [(lam y_96_int_98
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_96_int_98])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_85_int_88
                                                                    [(lam y_86_int_89
                                                                    [(builtin subtractInteger)
                                                                    x_85_int_88
                                                                    y_86_int_89])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]]])
                                                                    [(lam x_77_int_80
                                                                    [(lam y_78_int_81
                                                                    [(builtin subtractInteger)
                                                                    x_77_int_80
                                                                    y_78_int_81])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]])
                                                                    [(lam x_69_int_72
                                                                    [(lam y_70_int_73
                                                                    [(builtin subtractInteger)
                                                                    x_69_int_72
                                                                    y_70_int_73])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]])]))]))]))
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam cc_unwrapped_362
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_362
                                                                    (con integer 2)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_106_int_110
                                                                    [(lam eq_result_111
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_111
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_106_int_110
                                                                    (con integer 0)]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NOW
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_142_int_145
                                                                    [(builtin lessThanInteger)
                                                                    WS_NOW
                                                                    y_142_int_145])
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
                                                                    MARKET_DATUM]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_PRICE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_226_int_229
                                                                    [(builtin lessThanInteger)
                                                                    WS_PRICE
                                                                    y_226_int_229])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL_uw_231
                                                                    [(lam WS_NEW_YES_uw_233
                                                                    [(lam WS_NEW_NO_uw_235
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_432
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_432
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
                                                                    [(lam pair_470
                                                                    [(lam txfields_464
                                                                    [(lam tl_465
                                                                    [(lam tl_466
                                                                    [(lam ash_outs_d_434
                                                                    [(lam ash_outs_l_435
                                                                    [(lam ash_out_436
                                                                    [(lam pair_459
                                                                    [(lam ash_out_fields_437
                                                                    [(lam ash_addr_438
                                                                    [(lam ash_addr_pair_439
                                                                    [(lam ash_addr_fields_440
                                                                    [(lam ash_pc_441
                                                                    [(lam ash_pc_pair_442
                                                                    [(lam ash_pc_tag_443
                                                                    [(lam ash_is_script_446
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_446
                                                                    (delay
                                                                    [(lam ash_pc_fields_444
                                                                    [(lam ash_hash_445
                                                                    [(lam ash_hash_eq_447
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_447
                                                                    (delay
                                                                    [(lam adatum_f_490
                                                                    [(lam adatum_f_491
                                                                    [(lam adatum_f_492
                                                                    [(lam adatum_f_495
                                                                    [(lam adatum_nil_481
                                                                    [(lam adatum_l_496
                                                                    [(lam adatum_l_497
                                                                    [(lam adatum_l_498
                                                                    [(lam adatum_l_499
                                                                    [(lam adatum_l_500
                                                                    [(lam adatum_l_501
                                                                    [(lam adatum_l_502
                                                                    [(lam adatum_l_503
                                                                    [(lam adatum_l_504
                                                                    [(lam adatum_exp_484
                                                                    [(lam pair_524
                                                                    [(lam txfields_518
                                                                    [(lam tl_519
                                                                    [(lam tl_520
                                                                    [(lam outputs_d_473
                                                                    [(lam outputs_l_474
                                                                    [(lam txout_475
                                                                    [(lam pair_513
                                                                    [(lam outfields_476
                                                                    [(lam tl_508
                                                                    [(lam tl_509
                                                                    [(lam outdatum_477
                                                                    [(lam dpair_478
                                                                    [(lam dfields_479
                                                                    [(lam adatum_480
                                                                    [(lam eq_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_485
                                                                    (delay
                                                                    [(lam WS_LOV_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_645
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_645
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LOV_AT_OUT
                                                                    WS_NEW_COLLATERAL_uw_231]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_YES
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_699
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_699
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_YES
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_NO
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_753
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_753
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_NO
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_716
                                                                    [(lam lookup_fn_736
                                                                    [lookup_fn_736
                                                                    voa_outer_p_716])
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
                                                                    (lam lookup_lst_737
                                                                    [(lam lookup_empty_738
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_738
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_739
                                                                    [(lam lookup_key_740
                                                                    [(lam lookup_match_741
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_741
                                                                    (delay
                                                                    [(lam voa_inner_m_717
                                                                    [(lam voa_inner_p_718
                                                                    [(lam lookup_fn_722
                                                                    [lookup_fn_722
                                                                    voa_inner_p_718])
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
                                                                    (lam lookup_lst_723
                                                                    [(lam lookup_empty_724
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_724
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_725
                                                                    [(lam lookup_key_726
                                                                    [(lam lookup_match_727
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_727
                                                                    (delay
                                                                    [(lam voa_amount_d_719
                                                                    [(builtin unIData)
                                                                    voa_amount_d_719])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_725]])
                                                                    (delay
                                                                    [(lam lookup_tail_728
                                                                    [lookup_self
                                                                    lookup_tail_728])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_723]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_726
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
                                                                    MARKET_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_725]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_723]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_723]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_717]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_739]])
                                                                    (delay
                                                                    [(lam lookup_tail_742
                                                                    [lookup_self
                                                                    lookup_tail_742])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_737]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_740
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_739]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_737]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_737]]))]])
                                                                    [(lam pair_713
                                                                    [(lam txfields_703
                                                                    [(lam tl_704
                                                                    [(lam tl_705
                                                                    [(lam tl_706
                                                                    [(lam tl_707
                                                                    [(lam vom_mint_d_700
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_700])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_707]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_706]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_705]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_704]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_703]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_713]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_662
                                                                    [(lam lookup_fn_682
                                                                    [lookup_fn_682
                                                                    voa_outer_p_662])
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
                                                                    (lam lookup_lst_683
                                                                    [(lam lookup_empty_684
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_684
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_685
                                                                    [(lam lookup_key_686
                                                                    [(lam lookup_match_687
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_687
                                                                    (delay
                                                                    [(lam voa_inner_m_663
                                                                    [(lam voa_inner_p_664
                                                                    [(lam lookup_fn_668
                                                                    [lookup_fn_668
                                                                    voa_inner_p_664])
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
                                                                    (lam lookup_lst_669
                                                                    [(lam lookup_empty_670
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_670
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_671
                                                                    [(lam lookup_key_672
                                                                    [(lam lookup_match_673
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_673
                                                                    (delay
                                                                    [(lam voa_amount_d_665
                                                                    [(builtin unIData)
                                                                    voa_amount_d_665])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_671]])
                                                                    (delay
                                                                    [(lam lookup_tail_674
                                                                    [lookup_self
                                                                    lookup_tail_674])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_669]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_672
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_671]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_669]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_669]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_663]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_685]])
                                                                    (delay
                                                                    [(lam lookup_tail_688
                                                                    [lookup_self
                                                                    lookup_tail_688])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_683]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_686
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_685]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_683]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_683]]))]])
                                                                    [(lam pair_659
                                                                    [(lam txfields_649
                                                                    [(lam tl_650
                                                                    [(lam tl_651
                                                                    [(lam tl_652
                                                                    [(lam tl_653
                                                                    [(lam vom_mint_d_646
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_646])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_653]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_652]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_651]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_650]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_649]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_659]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_554
                                                                    [(lam sov_name_b_555
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam sov_outs_d_546
                                                                    [(lam sov_outs_l_547
                                                                    [(lam sov_walker_548
                                                                    [sov_walker_548
                                                                    sov_outs_l_547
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
                                                                    (lam sov_self_549
                                                                    (lam sov_lst_550
                                                                    (lam sov_acc_551
                                                                    [(lam sov_empty_570
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_570
                                                                    (delay
                                                                    sov_acc_551)
                                                                    (delay
                                                                    [(lam sov_head_556
                                                                    [(lam pair_627
                                                                    [(lam sov_toflds_557
                                                                    [(lam sov_addr_558
                                                                    [(lam pair_623
                                                                    [(lam sov_aflds_559
                                                                    [(lam sov_cred_560
                                                                    [(lam sov_cpair_561
                                                                    [(lam sov_ctag_562
                                                                    [(lam sov_isscr_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_571
                                                                    (delay
                                                                    [(lam sov_cflds_563
                                                                    [(lam sov_ahash_564
                                                                    [(lam sov_hashe_572
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_572
                                                                    (delay
                                                                    [(lam tl_613
                                                                    [(lam sov_val_565
                                                                    [(lam sov_outer_566
                                                                    [(lam sov_amt_567
                                                                    [(lam sov_acc1_568
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc1_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_551
                                                                    sov_amt_567]])
                                                                    [(lam lookup_fn_599
                                                                    [lookup_fn_599
                                                                    sov_outer_566])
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
                                                                    (lam lookup_lst_600
                                                                    [(lam lookup_empty_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_601
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_602
                                                                    [(lam lookup_key_603
                                                                    [(lam lookup_match_604
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_604
                                                                    (delay
                                                                    [(lam voa_inner_m_580
                                                                    [(lam voa_inner_p_581
                                                                    [(lam lookup_fn_585
                                                                    [lookup_fn_585
                                                                    voa_inner_p_581])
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
                                                                    (lam lookup_lst_586
                                                                    [(lam lookup_empty_587
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_587
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_588
                                                                    [(lam lookup_key_589
                                                                    [(lam lookup_match_590
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_590
                                                                    (delay
                                                                    [(lam voa_amount_d_582
                                                                    [(builtin unIData)
                                                                    voa_amount_d_582])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_588]])
                                                                    (delay
                                                                    [(lam lookup_tail_591
                                                                    [lookup_self
                                                                    lookup_tail_591])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_586]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_589
                                                                    sov_name_b_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_586]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_586]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_580]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_602]])
                                                                    (delay
                                                                    [(lam lookup_tail_605
                                                                    [lookup_self
                                                                    lookup_tail_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_600]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_603
                                                                    sov_policy_b_554]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_600]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_600]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_613]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_557]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_564
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_563]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_561]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_562
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_561]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_560]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_559]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_623]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_557]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_550]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_550]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_546]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_634]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_633]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_632]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_638]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_480
                                                                    adatum_exp_484]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_479]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_478]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_509]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_476]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_513]])
                                                                    [(builtin unConstrData)
                                                                    txout_475]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_474]])
                                                                    [(builtin unListData)
                                                                    outputs_d_473]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_520]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_519]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_524]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_504]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]
                                                                    adatum_l_503]])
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
                                                                    MARKET_DATUM]]]]
                                                                    adatum_l_502]])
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
                                                                    MARKET_DATUM]]]]]
                                                                    adatum_l_501]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_490
                                                                    adatum_l_500]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_491
                                                                    adatum_l_499]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_492
                                                                    adatum_l_498]])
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
                                                                    MARKET_DATUM]]]]]]]]]
                                                                    adatum_l_497]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]]]]]]
                                                                    adatum_l_496]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_495
                                                                    adatum_nil_481]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    (con integer 2)]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NO_uw_235]])
                                                                    [(builtin iData)
                                                                    WS_NEW_YES_uw_233]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL_uw_231]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_445
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_442]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_443
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_442]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_439]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_437]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_459]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_436]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_435]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_434]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_466]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_464]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_470]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])]))
                                                                    [(lam pair_425
                                                                    [(lam txfields_419
                                                                    [(lam tl_420
                                                                    [(lam tl_421
                                                                    [(lam cto_outs_d_374
                                                                    [(lam cto_outs_l_375
                                                                    [(lam cto_walker_376
                                                                    [cto_walker_376
                                                                    cto_outs_l_375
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
                                                                    (lam cto_self_377
                                                                    (lam cto_lst_378
                                                                    (lam cto_acc_379
                                                                    [(lam cto_empty_393
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_393
                                                                    (delay
                                                                    cto_acc_379)
                                                                    (delay
                                                                    [(lam cto_head_382
                                                                    [(lam pair_414
                                                                    [(lam cto_toflds_383
                                                                    [(lam cto_addr_384
                                                                    [(lam pair_410
                                                                    [(lam cto_aflds_385
                                                                    [(lam cto_cred_386
                                                                    [(lam cto_cpair_387
                                                                    [(lam cto_ctag_388
                                                                    [(lam cto_isscr_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_394
                                                                    (delay
                                                                    [(lam cto_cflds_389
                                                                    [(lam cto_hash_390
                                                                    [(lam cto_hashe_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_395
                                                                    (delay
                                                                    [(lam cto_acc1_391
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc1_391])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_379
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_390
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_387]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_388
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_387]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_386]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_385]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_378]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_378]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_421]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_419]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_425]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])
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
                                                                    MARKET_DATUM]]]]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]])
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL_uw_231
                                                                    [(lam WS_NEW_YES_uw_233
                                                                    [(lam WS_NEW_NO_uw_235
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_432
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_432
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
                                                                    [(lam pair_470
                                                                    [(lam txfields_464
                                                                    [(lam tl_465
                                                                    [(lam tl_466
                                                                    [(lam ash_outs_d_434
                                                                    [(lam ash_outs_l_435
                                                                    [(lam ash_out_436
                                                                    [(lam pair_459
                                                                    [(lam ash_out_fields_437
                                                                    [(lam ash_addr_438
                                                                    [(lam ash_addr_pair_439
                                                                    [(lam ash_addr_fields_440
                                                                    [(lam ash_pc_441
                                                                    [(lam ash_pc_pair_442
                                                                    [(lam ash_pc_tag_443
                                                                    [(lam ash_is_script_446
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_446
                                                                    (delay
                                                                    [(lam ash_pc_fields_444
                                                                    [(lam ash_hash_445
                                                                    [(lam ash_hash_eq_447
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_447
                                                                    (delay
                                                                    [(lam adatum_f_490
                                                                    [(lam adatum_f_491
                                                                    [(lam adatum_f_492
                                                                    [(lam adatum_f_495
                                                                    [(lam adatum_nil_481
                                                                    [(lam adatum_l_496
                                                                    [(lam adatum_l_497
                                                                    [(lam adatum_l_498
                                                                    [(lam adatum_l_499
                                                                    [(lam adatum_l_500
                                                                    [(lam adatum_l_501
                                                                    [(lam adatum_l_502
                                                                    [(lam adatum_l_503
                                                                    [(lam adatum_l_504
                                                                    [(lam adatum_exp_484
                                                                    [(lam pair_524
                                                                    [(lam txfields_518
                                                                    [(lam tl_519
                                                                    [(lam tl_520
                                                                    [(lam outputs_d_473
                                                                    [(lam outputs_l_474
                                                                    [(lam txout_475
                                                                    [(lam pair_513
                                                                    [(lam outfields_476
                                                                    [(lam tl_508
                                                                    [(lam tl_509
                                                                    [(lam outdatum_477
                                                                    [(lam dpair_478
                                                                    [(lam dfields_479
                                                                    [(lam adatum_480
                                                                    [(lam eq_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_485
                                                                    (delay
                                                                    [(lam WS_LOV_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_645
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_645
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LOV_AT_OUT
                                                                    WS_NEW_COLLATERAL_uw_231]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_YES
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_699
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_699
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_YES
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_NO
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_753
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_753
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_NO
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_716
                                                                    [(lam lookup_fn_736
                                                                    [lookup_fn_736
                                                                    voa_outer_p_716])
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
                                                                    (lam lookup_lst_737
                                                                    [(lam lookup_empty_738
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_738
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_739
                                                                    [(lam lookup_key_740
                                                                    [(lam lookup_match_741
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_741
                                                                    (delay
                                                                    [(lam voa_inner_m_717
                                                                    [(lam voa_inner_p_718
                                                                    [(lam lookup_fn_722
                                                                    [lookup_fn_722
                                                                    voa_inner_p_718])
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
                                                                    (lam lookup_lst_723
                                                                    [(lam lookup_empty_724
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_724
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_725
                                                                    [(lam lookup_key_726
                                                                    [(lam lookup_match_727
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_727
                                                                    (delay
                                                                    [(lam voa_amount_d_719
                                                                    [(builtin unIData)
                                                                    voa_amount_d_719])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_725]])
                                                                    (delay
                                                                    [(lam lookup_tail_728
                                                                    [lookup_self
                                                                    lookup_tail_728])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_723]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_726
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
                                                                    MARKET_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_725]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_723]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_723]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_717]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_739]])
                                                                    (delay
                                                                    [(lam lookup_tail_742
                                                                    [lookup_self
                                                                    lookup_tail_742])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_737]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_740
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_739]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_737]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_737]]))]])
                                                                    [(lam pair_713
                                                                    [(lam txfields_703
                                                                    [(lam tl_704
                                                                    [(lam tl_705
                                                                    [(lam tl_706
                                                                    [(lam tl_707
                                                                    [(lam vom_mint_d_700
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_700])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_707]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_706]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_705]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_704]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_703]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_713]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_662
                                                                    [(lam lookup_fn_682
                                                                    [lookup_fn_682
                                                                    voa_outer_p_662])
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
                                                                    (lam lookup_lst_683
                                                                    [(lam lookup_empty_684
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_684
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_685
                                                                    [(lam lookup_key_686
                                                                    [(lam lookup_match_687
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_687
                                                                    (delay
                                                                    [(lam voa_inner_m_663
                                                                    [(lam voa_inner_p_664
                                                                    [(lam lookup_fn_668
                                                                    [lookup_fn_668
                                                                    voa_inner_p_664])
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
                                                                    (lam lookup_lst_669
                                                                    [(lam lookup_empty_670
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_670
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_671
                                                                    [(lam lookup_key_672
                                                                    [(lam lookup_match_673
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_673
                                                                    (delay
                                                                    [(lam voa_amount_d_665
                                                                    [(builtin unIData)
                                                                    voa_amount_d_665])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_671]])
                                                                    (delay
                                                                    [(lam lookup_tail_674
                                                                    [lookup_self
                                                                    lookup_tail_674])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_669]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_672
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_671]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_669]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_669]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_663]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_685]])
                                                                    (delay
                                                                    [(lam lookup_tail_688
                                                                    [lookup_self
                                                                    lookup_tail_688])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_683]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_686
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_685]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_683]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_683]]))]])
                                                                    [(lam pair_659
                                                                    [(lam txfields_649
                                                                    [(lam tl_650
                                                                    [(lam tl_651
                                                                    [(lam tl_652
                                                                    [(lam tl_653
                                                                    [(lam vom_mint_d_646
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_646])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_653]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_652]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_651]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_650]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_649]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_659]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_554
                                                                    [(lam sov_name_b_555
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam sov_outs_d_546
                                                                    [(lam sov_outs_l_547
                                                                    [(lam sov_walker_548
                                                                    [sov_walker_548
                                                                    sov_outs_l_547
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
                                                                    (lam sov_self_549
                                                                    (lam sov_lst_550
                                                                    (lam sov_acc_551
                                                                    [(lam sov_empty_570
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_570
                                                                    (delay
                                                                    sov_acc_551)
                                                                    (delay
                                                                    [(lam sov_head_556
                                                                    [(lam pair_627
                                                                    [(lam sov_toflds_557
                                                                    [(lam sov_addr_558
                                                                    [(lam pair_623
                                                                    [(lam sov_aflds_559
                                                                    [(lam sov_cred_560
                                                                    [(lam sov_cpair_561
                                                                    [(lam sov_ctag_562
                                                                    [(lam sov_isscr_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_571
                                                                    (delay
                                                                    [(lam sov_cflds_563
                                                                    [(lam sov_ahash_564
                                                                    [(lam sov_hashe_572
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_572
                                                                    (delay
                                                                    [(lam tl_613
                                                                    [(lam sov_val_565
                                                                    [(lam sov_outer_566
                                                                    [(lam sov_amt_567
                                                                    [(lam sov_acc1_568
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc1_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_551
                                                                    sov_amt_567]])
                                                                    [(lam lookup_fn_599
                                                                    [lookup_fn_599
                                                                    sov_outer_566])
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
                                                                    (lam lookup_lst_600
                                                                    [(lam lookup_empty_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_601
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_602
                                                                    [(lam lookup_key_603
                                                                    [(lam lookup_match_604
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_604
                                                                    (delay
                                                                    [(lam voa_inner_m_580
                                                                    [(lam voa_inner_p_581
                                                                    [(lam lookup_fn_585
                                                                    [lookup_fn_585
                                                                    voa_inner_p_581])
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
                                                                    (lam lookup_lst_586
                                                                    [(lam lookup_empty_587
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_587
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_588
                                                                    [(lam lookup_key_589
                                                                    [(lam lookup_match_590
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_590
                                                                    (delay
                                                                    [(lam voa_amount_d_582
                                                                    [(builtin unIData)
                                                                    voa_amount_d_582])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_588]])
                                                                    (delay
                                                                    [(lam lookup_tail_591
                                                                    [lookup_self
                                                                    lookup_tail_591])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_586]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_589
                                                                    sov_name_b_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_586]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_586]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_580]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_602]])
                                                                    (delay
                                                                    [(lam lookup_tail_605
                                                                    [lookup_self
                                                                    lookup_tail_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_600]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_603
                                                                    sov_policy_b_554]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_600]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_600]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_613]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_557]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_564
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_563]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_561]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_562
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_561]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_560]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_559]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_623]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_557]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_550]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_550]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_546]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_634]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_633]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_632]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_638]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_480
                                                                    adatum_exp_484]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_479]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_478]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_509]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_476]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_513]])
                                                                    [(builtin unConstrData)
                                                                    txout_475]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_474]])
                                                                    [(builtin unListData)
                                                                    outputs_d_473]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_520]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_519]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_524]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_504]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]
                                                                    adatum_l_503]])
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
                                                                    MARKET_DATUM]]]]
                                                                    adatum_l_502]])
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
                                                                    MARKET_DATUM]]]]]
                                                                    adatum_l_501]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_490
                                                                    adatum_l_500]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_491
                                                                    adatum_l_499]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_492
                                                                    adatum_l_498]])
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
                                                                    MARKET_DATUM]]]]]]]]]
                                                                    adatum_l_497]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]]]]]]
                                                                    adatum_l_496]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_495
                                                                    adatum_nil_481]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    (con integer 1)]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NO_uw_235]])
                                                                    [(builtin iData)
                                                                    WS_NEW_YES_uw_233]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL_uw_231]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_445
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_442]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_443
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_442]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_439]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_437]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_459]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_436]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_435]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_434]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_466]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_464]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_470]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])]))
                                                                    [(lam pair_425
                                                                    [(lam txfields_419
                                                                    [(lam tl_420
                                                                    [(lam tl_421
                                                                    [(lam cto_outs_d_374
                                                                    [(lam cto_outs_l_375
                                                                    [(lam cto_walker_376
                                                                    [cto_walker_376
                                                                    cto_outs_l_375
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
                                                                    (lam cto_self_377
                                                                    (lam cto_lst_378
                                                                    (lam cto_acc_379
                                                                    [(lam cto_empty_393
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_393
                                                                    (delay
                                                                    cto_acc_379)
                                                                    (delay
                                                                    [(lam cto_head_382
                                                                    [(lam pair_414
                                                                    [(lam cto_toflds_383
                                                                    [(lam cto_addr_384
                                                                    [(lam pair_410
                                                                    [(lam cto_aflds_385
                                                                    [(lam cto_cred_386
                                                                    [(lam cto_cpair_387
                                                                    [(lam cto_ctag_388
                                                                    [(lam cto_isscr_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_394
                                                                    (delay
                                                                    [(lam cto_cflds_389
                                                                    [(lam cto_hash_390
                                                                    [(lam cto_hashe_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_395
                                                                    (delay
                                                                    [(lam cto_acc1_391
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc1_391])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_379
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_390
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_387]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_388
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_387]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_386]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_385]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_378]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_378]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_421]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_419]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_425]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])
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
                                                                    MARKET_DATUM]]]]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]])]))
                                                                    [(lam pair_222
                                                                    [(lam txfields_218
                                                                    [(lam tl_219
                                                                    [(lam rrid_ins_d_147
                                                                    [(lam rrid_ins_l_148
                                                                    [(lam rrid_walker_149
                                                                    [rrid_walker_149
                                                                    rrid_ins_l_148])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam rrid_self_150
                                                                    (lam rrid_lst_151
                                                                    [(lam rrid_empty_174
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_empty_174
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rrid_head_153
                                                                    [(lam pair_213
                                                                    [(lam rrid_iflds_154
                                                                    [(lam tl_210
                                                                    [(lam rrid_txout_155
                                                                    [(lam pair_207
                                                                    [(lam rrid_toflds_156
                                                                    [(lam rrid_addr_157
                                                                    [(lam pair_203
                                                                    [(lam rrid_aflds_158
                                                                    [(lam rrid_cred_159
                                                                    [(lam rrid_cpair_160
                                                                    [(lam rrid_ctag_161
                                                                    [(lam rrid_isscr_175
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_isscr_175
                                                                    (delay
                                                                    [(lam rrid_cflds_162
                                                                    [(lam rrid_ahash_163
                                                                    [(lam rrid_hashe_176
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_hashe_176
                                                                    (delay
                                                                    [(lam tl_193
                                                                    [(lam tl_194
                                                                    [(lam rrid_dat_d_164
                                                                    [(lam rrid_dat_p_165
                                                                    [(lam rrid_dat_t_166
                                                                    [(lam rrid_isinl_177
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_isinl_177
                                                                    (delay
                                                                    [(lam rrid_dat_f_167
                                                                    [(lam rrid_inl_d_168
                                                                    [(lam rrid_inl_p_169
                                                                    [(lam rrid_inl_f_170
                                                                    [(lam rrid_tgt_d_171
                                                                    [(builtin unIData)
                                                                    rrid_tgt_d_171])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_inl_f_170]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_inl_p_169]])
                                                                    [(builtin unConstrData)
                                                                    rrid_inl_d_168]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_dat_f_167]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_dat_p_165]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rrid_dat_t_166
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rrid_dat_p_165]])
                                                                    [(builtin unConstrData)
                                                                    rrid_dat_d_164]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_194]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_193]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_toflds_156]])
                                                                    (delay
                                                                    [(lam rrid_tail_173
                                                                    [rrid_self_150
                                                                    rrid_tail_173])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_lst_151]])]))
                                                                    [(builtin equalsData)
                                                                    rrid_ahash_163
                                                                    ORACLE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_cflds_162]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_cpair_160]])
                                                                    (delay
                                                                    [(lam rrid_tail_173
                                                                    [rrid_self_150
                                                                    rrid_tail_173])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_lst_151]])]))
                                                                    [(builtin equalsInteger)
                                                                    rrid_ctag_161
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rrid_cpair_160]])
                                                                    [(builtin unConstrData)
                                                                    rrid_cred_159]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_aflds_158]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_203]])
                                                                    [(builtin unConstrData)
                                                                    rrid_addr_157]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_toflds_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_207]])
                                                                    [(builtin unConstrData)
                                                                    rrid_txout_155]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_210]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_iflds_154]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_213]])
                                                                    [(builtin unConstrData)
                                                                    rrid_head_153]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_lst_151]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rrid_lst_151]]))]])
                                                                    [(builtin unListData)
                                                                    rrid_ins_d_147]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_219]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_218]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_222]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])]))
                                                                    [(lam vf_ctx_pair
                                                                    [(lam vf_ctx_fields
                                                                    [(lam tl_124
                                                                    [(lam tl_125
                                                                    [(lam tl_126
                                                                    [(lam tl_127
                                                                    [(lam tl_128
                                                                    [(lam tl_129
                                                                    [(lam tl_130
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
                                                                    tl_130]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_129]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_128]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_127]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_126]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_125]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_124]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])]))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_357
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_357
                                                                    (con integer 3)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_237_int_241
                                                                    [(lam eq_result_242
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_242
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_237_int_241
                                                                    (con integer 1)]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_244_int_248
                                                                    [(lam gt_result_249
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_249
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_244_int_248]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_251_int_255
                                                                    [(lam y_252_int_256
                                                                    [(builtin lessThanInteger)
                                                                    y_252_int_256
                                                                    x_251_int_255])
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
                                                                    MARKET_DATUM]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_259_int_263
                                                                    [(lam y_260_int_264
                                                                    [(builtin lessThanInteger)
                                                                    y_260_int_264
                                                                    x_259_int_263])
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
                                                                    MARKET_DATUM]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL
                                                                    [(lam WS_NEW_YES
                                                                    [(lam WS_NEW_NO_uw_283
                                                                    [(lam WS_NEW_OUTCOME_uw_285
                                                                    [(lam WS_EXPECTED_YES
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_432
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_432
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
                                                                    [(lam pair_470
                                                                    [(lam txfields_464
                                                                    [(lam tl_465
                                                                    [(lam tl_466
                                                                    [(lam ash_outs_d_434
                                                                    [(lam ash_outs_l_435
                                                                    [(lam ash_out_436
                                                                    [(lam pair_459
                                                                    [(lam ash_out_fields_437
                                                                    [(lam ash_addr_438
                                                                    [(lam ash_addr_pair_439
                                                                    [(lam ash_addr_fields_440
                                                                    [(lam ash_pc_441
                                                                    [(lam ash_pc_pair_442
                                                                    [(lam ash_pc_tag_443
                                                                    [(lam ash_is_script_446
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_446
                                                                    (delay
                                                                    [(lam ash_pc_fields_444
                                                                    [(lam ash_hash_445
                                                                    [(lam ash_hash_eq_447
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_447
                                                                    (delay
                                                                    [(lam adatum_f_490
                                                                    [(lam adatum_f_491
                                                                    [(lam adatum_f_492
                                                                    [(lam adatum_f_495
                                                                    [(lam adatum_nil_481
                                                                    [(lam adatum_l_496
                                                                    [(lam adatum_l_497
                                                                    [(lam adatum_l_498
                                                                    [(lam adatum_l_499
                                                                    [(lam adatum_l_500
                                                                    [(lam adatum_l_501
                                                                    [(lam adatum_l_502
                                                                    [(lam adatum_l_503
                                                                    [(lam adatum_l_504
                                                                    [(lam adatum_exp_484
                                                                    [(lam pair_524
                                                                    [(lam txfields_518
                                                                    [(lam tl_519
                                                                    [(lam tl_520
                                                                    [(lam outputs_d_473
                                                                    [(lam outputs_l_474
                                                                    [(lam txout_475
                                                                    [(lam pair_513
                                                                    [(lam outfields_476
                                                                    [(lam tl_508
                                                                    [(lam tl_509
                                                                    [(lam outdatum_477
                                                                    [(lam dpair_478
                                                                    [(lam dfields_479
                                                                    [(lam adatum_480
                                                                    [(lam eq_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_485
                                                                    (delay
                                                                    [(lam WS_LOV_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_645
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_645
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LOV_AT_OUT
                                                                    WS_NEW_COLLATERAL]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_YES
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_699
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_699
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_YES
                                                                    WS_EXPECTED_YES]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_NO
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_753
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_753
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_NO
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_716
                                                                    [(lam lookup_fn_736
                                                                    [lookup_fn_736
                                                                    voa_outer_p_716])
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
                                                                    (lam lookup_lst_737
                                                                    [(lam lookup_empty_738
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_738
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_739
                                                                    [(lam lookup_key_740
                                                                    [(lam lookup_match_741
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_741
                                                                    (delay
                                                                    [(lam voa_inner_m_717
                                                                    [(lam voa_inner_p_718
                                                                    [(lam lookup_fn_722
                                                                    [lookup_fn_722
                                                                    voa_inner_p_718])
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
                                                                    (lam lookup_lst_723
                                                                    [(lam lookup_empty_724
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_724
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_725
                                                                    [(lam lookup_key_726
                                                                    [(lam lookup_match_727
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_727
                                                                    (delay
                                                                    [(lam voa_amount_d_719
                                                                    [(builtin unIData)
                                                                    voa_amount_d_719])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_725]])
                                                                    (delay
                                                                    [(lam lookup_tail_728
                                                                    [lookup_self
                                                                    lookup_tail_728])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_723]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_726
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
                                                                    MARKET_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_725]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_723]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_723]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_717]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_739]])
                                                                    (delay
                                                                    [(lam lookup_tail_742
                                                                    [lookup_self
                                                                    lookup_tail_742])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_737]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_740
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_739]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_737]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_737]]))]])
                                                                    [(lam pair_713
                                                                    [(lam txfields_703
                                                                    [(lam tl_704
                                                                    [(lam tl_705
                                                                    [(lam tl_706
                                                                    [(lam tl_707
                                                                    [(lam vom_mint_d_700
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_700])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_707]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_706]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_705]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_704]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_703]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_713]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_662
                                                                    [(lam lookup_fn_682
                                                                    [lookup_fn_682
                                                                    voa_outer_p_662])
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
                                                                    (lam lookup_lst_683
                                                                    [(lam lookup_empty_684
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_684
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_685
                                                                    [(lam lookup_key_686
                                                                    [(lam lookup_match_687
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_687
                                                                    (delay
                                                                    [(lam voa_inner_m_663
                                                                    [(lam voa_inner_p_664
                                                                    [(lam lookup_fn_668
                                                                    [lookup_fn_668
                                                                    voa_inner_p_664])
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
                                                                    (lam lookup_lst_669
                                                                    [(lam lookup_empty_670
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_670
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_671
                                                                    [(lam lookup_key_672
                                                                    [(lam lookup_match_673
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_673
                                                                    (delay
                                                                    [(lam voa_amount_d_665
                                                                    [(builtin unIData)
                                                                    voa_amount_d_665])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_671]])
                                                                    (delay
                                                                    [(lam lookup_tail_674
                                                                    [lookup_self
                                                                    lookup_tail_674])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_669]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_672
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_671]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_669]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_669]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_663]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_685]])
                                                                    (delay
                                                                    [(lam lookup_tail_688
                                                                    [lookup_self
                                                                    lookup_tail_688])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_683]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_686
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_685]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_683]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_683]]))]])
                                                                    [(lam pair_659
                                                                    [(lam txfields_649
                                                                    [(lam tl_650
                                                                    [(lam tl_651
                                                                    [(lam tl_652
                                                                    [(lam tl_653
                                                                    [(lam vom_mint_d_646
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_646])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_653]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_652]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_651]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_650]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_649]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_659]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_554
                                                                    [(lam sov_name_b_555
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam sov_outs_d_546
                                                                    [(lam sov_outs_l_547
                                                                    [(lam sov_walker_548
                                                                    [sov_walker_548
                                                                    sov_outs_l_547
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
                                                                    (lam sov_self_549
                                                                    (lam sov_lst_550
                                                                    (lam sov_acc_551
                                                                    [(lam sov_empty_570
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_570
                                                                    (delay
                                                                    sov_acc_551)
                                                                    (delay
                                                                    [(lam sov_head_556
                                                                    [(lam pair_627
                                                                    [(lam sov_toflds_557
                                                                    [(lam sov_addr_558
                                                                    [(lam pair_623
                                                                    [(lam sov_aflds_559
                                                                    [(lam sov_cred_560
                                                                    [(lam sov_cpair_561
                                                                    [(lam sov_ctag_562
                                                                    [(lam sov_isscr_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_571
                                                                    (delay
                                                                    [(lam sov_cflds_563
                                                                    [(lam sov_ahash_564
                                                                    [(lam sov_hashe_572
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_572
                                                                    (delay
                                                                    [(lam tl_613
                                                                    [(lam sov_val_565
                                                                    [(lam sov_outer_566
                                                                    [(lam sov_amt_567
                                                                    [(lam sov_acc1_568
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc1_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_551
                                                                    sov_amt_567]])
                                                                    [(lam lookup_fn_599
                                                                    [lookup_fn_599
                                                                    sov_outer_566])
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
                                                                    (lam lookup_lst_600
                                                                    [(lam lookup_empty_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_601
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_602
                                                                    [(lam lookup_key_603
                                                                    [(lam lookup_match_604
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_604
                                                                    (delay
                                                                    [(lam voa_inner_m_580
                                                                    [(lam voa_inner_p_581
                                                                    [(lam lookup_fn_585
                                                                    [lookup_fn_585
                                                                    voa_inner_p_581])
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
                                                                    (lam lookup_lst_586
                                                                    [(lam lookup_empty_587
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_587
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_588
                                                                    [(lam lookup_key_589
                                                                    [(lam lookup_match_590
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_590
                                                                    (delay
                                                                    [(lam voa_amount_d_582
                                                                    [(builtin unIData)
                                                                    voa_amount_d_582])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_588]])
                                                                    (delay
                                                                    [(lam lookup_tail_591
                                                                    [lookup_self
                                                                    lookup_tail_591])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_586]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_589
                                                                    sov_name_b_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_586]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_586]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_580]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_602]])
                                                                    (delay
                                                                    [(lam lookup_tail_605
                                                                    [lookup_self
                                                                    lookup_tail_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_600]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_603
                                                                    sov_policy_b_554]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_600]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_600]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_613]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_557]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_564
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_563]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_561]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_562
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_561]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_560]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_559]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_623]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_557]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_550]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_550]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_546]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_634]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_633]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_632]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_638]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_480
                                                                    adatum_exp_484]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_479]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_478]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_509]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_476]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_513]])
                                                                    [(builtin unConstrData)
                                                                    txout_475]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_474]])
                                                                    [(builtin unListData)
                                                                    outputs_d_473]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_520]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_519]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_524]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_504]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]
                                                                    adatum_l_503]])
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
                                                                    MARKET_DATUM]]]]
                                                                    adatum_l_502]])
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
                                                                    MARKET_DATUM]]]]]
                                                                    adatum_l_501]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_490
                                                                    adatum_l_500]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_491
                                                                    adatum_l_499]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_492
                                                                    adatum_l_498]])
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
                                                                    MARKET_DATUM]]]]]]]]]
                                                                    adatum_l_497]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]]]]]]
                                                                    adatum_l_496]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_495
                                                                    adatum_nil_481]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_OUTCOME_uw_285]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NO_uw_283]])
                                                                    [(builtin iData)
                                                                    WS_NEW_YES]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_445
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_442]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_443
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_442]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_439]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_437]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_459]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_436]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_435]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_434]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_466]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_464]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_470]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])]))
                                                                    [(lam pair_425
                                                                    [(lam txfields_419
                                                                    [(lam tl_420
                                                                    [(lam tl_421
                                                                    [(lam cto_outs_d_374
                                                                    [(lam cto_outs_l_375
                                                                    [(lam cto_walker_376
                                                                    [cto_walker_376
                                                                    cto_outs_l_375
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
                                                                    (lam cto_self_377
                                                                    (lam cto_lst_378
                                                                    (lam cto_acc_379
                                                                    [(lam cto_empty_393
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_393
                                                                    (delay
                                                                    cto_acc_379)
                                                                    (delay
                                                                    [(lam cto_head_382
                                                                    [(lam pair_414
                                                                    [(lam cto_toflds_383
                                                                    [(lam cto_addr_384
                                                                    [(lam pair_410
                                                                    [(lam cto_aflds_385
                                                                    [(lam cto_cred_386
                                                                    [(lam cto_cpair_387
                                                                    [(lam cto_ctag_388
                                                                    [(lam cto_isscr_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_394
                                                                    (delay
                                                                    [(lam cto_cflds_389
                                                                    [(lam cto_hash_390
                                                                    [(lam cto_hashe_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_395
                                                                    (delay
                                                                    [(lam cto_acc1_391
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc1_391])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_379
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_390
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_387]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_388
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_387]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_386]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_385]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_378]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_378]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_421]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_419]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_425]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])
                                                                    [(lam y_289_int_291
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_289_int_291])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]])
                                                                    [(lam x_276_int_279
                                                                    [(lam y_277_int_280
                                                                    [(builtin subtractInteger)
                                                                    x_276_int_279
                                                                    y_277_int_280])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]])
                                                                    [(lam x_268_int_271
                                                                    [(lam y_269_int_272
                                                                    [(builtin subtractInteger)
                                                                    x_268_int_271
                                                                    y_269_int_272])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]])]))]))]))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_352
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_352
                                                                    (con integer 4)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_293_int_297
                                                                    [(lam eq_result_298
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_298
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_293_int_297
                                                                    (con integer 2)]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_300_int_304
                                                                    [(lam gt_result_305
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_305
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_300_int_304]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_307_int_311
                                                                    [(lam y_308_int_312
                                                                    [(builtin lessThanInteger)
                                                                    y_308_int_312
                                                                    x_307_int_311])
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
                                                                    MARKET_DATUM]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_315_int_319
                                                                    [(lam y_316_int_320
                                                                    [(builtin lessThanInteger)
                                                                    y_316_int_320
                                                                    x_315_int_319])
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
                                                                    MARKET_DATUM]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL
                                                                    [(lam WS_NEW_YES_uw_331
                                                                    [(lam WS_NEW_NO
                                                                    [(lam WS_NEW_OUTCOME_uw_341
                                                                    [(lam WS_EXPECTED_NO
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_432
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_432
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
                                                                    [(lam pair_470
                                                                    [(lam txfields_464
                                                                    [(lam tl_465
                                                                    [(lam tl_466
                                                                    [(lam ash_outs_d_434
                                                                    [(lam ash_outs_l_435
                                                                    [(lam ash_out_436
                                                                    [(lam pair_459
                                                                    [(lam ash_out_fields_437
                                                                    [(lam ash_addr_438
                                                                    [(lam ash_addr_pair_439
                                                                    [(lam ash_addr_fields_440
                                                                    [(lam ash_pc_441
                                                                    [(lam ash_pc_pair_442
                                                                    [(lam ash_pc_tag_443
                                                                    [(lam ash_is_script_446
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_446
                                                                    (delay
                                                                    [(lam ash_pc_fields_444
                                                                    [(lam ash_hash_445
                                                                    [(lam ash_hash_eq_447
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_447
                                                                    (delay
                                                                    [(lam adatum_f_490
                                                                    [(lam adatum_f_491
                                                                    [(lam adatum_f_492
                                                                    [(lam adatum_f_495
                                                                    [(lam adatum_nil_481
                                                                    [(lam adatum_l_496
                                                                    [(lam adatum_l_497
                                                                    [(lam adatum_l_498
                                                                    [(lam adatum_l_499
                                                                    [(lam adatum_l_500
                                                                    [(lam adatum_l_501
                                                                    [(lam adatum_l_502
                                                                    [(lam adatum_l_503
                                                                    [(lam adatum_l_504
                                                                    [(lam adatum_exp_484
                                                                    [(lam pair_524
                                                                    [(lam txfields_518
                                                                    [(lam tl_519
                                                                    [(lam tl_520
                                                                    [(lam outputs_d_473
                                                                    [(lam outputs_l_474
                                                                    [(lam txout_475
                                                                    [(lam pair_513
                                                                    [(lam outfields_476
                                                                    [(lam tl_508
                                                                    [(lam tl_509
                                                                    [(lam outdatum_477
                                                                    [(lam dpair_478
                                                                    [(lam dfields_479
                                                                    [(lam adatum_480
                                                                    [(lam eq_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_485
                                                                    (delay
                                                                    [(lam WS_LOV_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_645
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_645
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LOV_AT_OUT
                                                                    WS_NEW_COLLATERAL]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_YES
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_699
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_699
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_YES
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_MINT_NO
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_753
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_753
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINT_NO
                                                                    WS_EXPECTED_NO]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_716
                                                                    [(lam lookup_fn_736
                                                                    [lookup_fn_736
                                                                    voa_outer_p_716])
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
                                                                    (lam lookup_lst_737
                                                                    [(lam lookup_empty_738
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_738
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_739
                                                                    [(lam lookup_key_740
                                                                    [(lam lookup_match_741
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_741
                                                                    (delay
                                                                    [(lam voa_inner_m_717
                                                                    [(lam voa_inner_p_718
                                                                    [(lam lookup_fn_722
                                                                    [lookup_fn_722
                                                                    voa_inner_p_718])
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
                                                                    (lam lookup_lst_723
                                                                    [(lam lookup_empty_724
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_724
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_725
                                                                    [(lam lookup_key_726
                                                                    [(lam lookup_match_727
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_727
                                                                    (delay
                                                                    [(lam voa_amount_d_719
                                                                    [(builtin unIData)
                                                                    voa_amount_d_719])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_725]])
                                                                    (delay
                                                                    [(lam lookup_tail_728
                                                                    [lookup_self
                                                                    lookup_tail_728])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_723]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_726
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
                                                                    MARKET_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_725]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_723]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_723]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_717]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_739]])
                                                                    (delay
                                                                    [(lam lookup_tail_742
                                                                    [lookup_self
                                                                    lookup_tail_742])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_737]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_740
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_739]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_737]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_737]]))]])
                                                                    [(lam pair_713
                                                                    [(lam txfields_703
                                                                    [(lam tl_704
                                                                    [(lam tl_705
                                                                    [(lam tl_706
                                                                    [(lam tl_707
                                                                    [(lam vom_mint_d_700
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_700])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_707]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_706]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_705]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_704]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_703]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_713]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_662
                                                                    [(lam lookup_fn_682
                                                                    [lookup_fn_682
                                                                    voa_outer_p_662])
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
                                                                    (lam lookup_lst_683
                                                                    [(lam lookup_empty_684
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_684
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_685
                                                                    [(lam lookup_key_686
                                                                    [(lam lookup_match_687
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_687
                                                                    (delay
                                                                    [(lam voa_inner_m_663
                                                                    [(lam voa_inner_p_664
                                                                    [(lam lookup_fn_668
                                                                    [lookup_fn_668
                                                                    voa_inner_p_664])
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
                                                                    (lam lookup_lst_669
                                                                    [(lam lookup_empty_670
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_670
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_671
                                                                    [(lam lookup_key_672
                                                                    [(lam lookup_match_673
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_673
                                                                    (delay
                                                                    [(lam voa_amount_d_665
                                                                    [(builtin unIData)
                                                                    voa_amount_d_665])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_671]])
                                                                    (delay
                                                                    [(lam lookup_tail_674
                                                                    [lookup_self
                                                                    lookup_tail_674])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_669]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_672
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_671]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_669]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_669]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_663]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_685]])
                                                                    (delay
                                                                    [(lam lookup_tail_688
                                                                    [lookup_self
                                                                    lookup_tail_688])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_683]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_686
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_685]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_683]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_683]]))]])
                                                                    [(lam pair_659
                                                                    [(lam txfields_649
                                                                    [(lam tl_650
                                                                    [(lam tl_651
                                                                    [(lam tl_652
                                                                    [(lam tl_653
                                                                    [(lam vom_mint_d_646
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_646])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_653]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_652]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_651]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_650]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_649]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_659]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_554
                                                                    [(lam sov_name_b_555
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam sov_outs_d_546
                                                                    [(lam sov_outs_l_547
                                                                    [(lam sov_walker_548
                                                                    [sov_walker_548
                                                                    sov_outs_l_547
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
                                                                    (lam sov_self_549
                                                                    (lam sov_lst_550
                                                                    (lam sov_acc_551
                                                                    [(lam sov_empty_570
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_570
                                                                    (delay
                                                                    sov_acc_551)
                                                                    (delay
                                                                    [(lam sov_head_556
                                                                    [(lam pair_627
                                                                    [(lam sov_toflds_557
                                                                    [(lam sov_addr_558
                                                                    [(lam pair_623
                                                                    [(lam sov_aflds_559
                                                                    [(lam sov_cred_560
                                                                    [(lam sov_cpair_561
                                                                    [(lam sov_ctag_562
                                                                    [(lam sov_isscr_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_571
                                                                    (delay
                                                                    [(lam sov_cflds_563
                                                                    [(lam sov_ahash_564
                                                                    [(lam sov_hashe_572
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_572
                                                                    (delay
                                                                    [(lam tl_613
                                                                    [(lam sov_val_565
                                                                    [(lam sov_outer_566
                                                                    [(lam sov_amt_567
                                                                    [(lam sov_acc1_568
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc1_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_551
                                                                    sov_amt_567]])
                                                                    [(lam lookup_fn_599
                                                                    [lookup_fn_599
                                                                    sov_outer_566])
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
                                                                    (lam lookup_lst_600
                                                                    [(lam lookup_empty_601
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_601
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_602
                                                                    [(lam lookup_key_603
                                                                    [(lam lookup_match_604
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_604
                                                                    (delay
                                                                    [(lam voa_inner_m_580
                                                                    [(lam voa_inner_p_581
                                                                    [(lam lookup_fn_585
                                                                    [lookup_fn_585
                                                                    voa_inner_p_581])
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
                                                                    (lam lookup_lst_586
                                                                    [(lam lookup_empty_587
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_587
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_588
                                                                    [(lam lookup_key_589
                                                                    [(lam lookup_match_590
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_590
                                                                    (delay
                                                                    [(lam voa_amount_d_582
                                                                    [(builtin unIData)
                                                                    voa_amount_d_582])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_588]])
                                                                    (delay
                                                                    [(lam lookup_tail_591
                                                                    [lookup_self
                                                                    lookup_tail_591])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_586]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_589
                                                                    sov_name_b_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_586]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_586]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_580]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_602]])
                                                                    (delay
                                                                    [(lam lookup_tail_605
                                                                    [lookup_self
                                                                    lookup_tail_605])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_600]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_603
                                                                    sov_policy_b_554]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_600]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_600]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_613]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_557]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_564
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_563]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_561]])
                                                                    (delay
                                                                    [(lam sov_tail_569
                                                                    [sov_self_549
                                                                    sov_tail_569
                                                                    sov_acc_551])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_550]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_562
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_561]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_560]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_559]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_623]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_558]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_557]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_550]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_550]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_546]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_634]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_633]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_632]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_638]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_480
                                                                    adatum_exp_484]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_479]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_478]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_477]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_509]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_508]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_476]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_513]])
                                                                    [(builtin unConstrData)
                                                                    txout_475]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_474]])
                                                                    [(builtin unListData)
                                                                    outputs_d_473]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_520]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_519]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_518]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_524]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_504]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]
                                                                    adatum_l_503]])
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
                                                                    MARKET_DATUM]]]]
                                                                    adatum_l_502]])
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
                                                                    MARKET_DATUM]]]]]
                                                                    adatum_l_501]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_490
                                                                    adatum_l_500]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_491
                                                                    adatum_l_499]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_492
                                                                    adatum_l_498]])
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
                                                                    MARKET_DATUM]]]]]]]]]
                                                                    adatum_l_497]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_DATUM]]]]]]]]]]
                                                                    adatum_l_496]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_495
                                                                    adatum_nil_481]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_OUTCOME_uw_341]])
                                                                    [(builtin iData)
                                                                    WS_NEW_NO]])
                                                                    [(builtin iData)
                                                                    WS_NEW_YES_uw_331]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_445
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_442]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_443
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_442]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_441]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_440]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_439]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_437]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_459]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_436]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_435]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_434]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_466]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_465]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_464]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_470]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]])]))
                                                                    [(lam pair_425
                                                                    [(lam txfields_419
                                                                    [(lam tl_420
                                                                    [(lam tl_421
                                                                    [(lam cto_outs_d_374
                                                                    [(lam cto_outs_l_375
                                                                    [(lam cto_walker_376
                                                                    [cto_walker_376
                                                                    cto_outs_l_375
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
                                                                    (lam cto_self_377
                                                                    (lam cto_lst_378
                                                                    (lam cto_acc_379
                                                                    [(lam cto_empty_393
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_393
                                                                    (delay
                                                                    cto_acc_379)
                                                                    (delay
                                                                    [(lam cto_head_382
                                                                    [(lam pair_414
                                                                    [(lam cto_toflds_383
                                                                    [(lam cto_addr_384
                                                                    [(lam pair_410
                                                                    [(lam cto_aflds_385
                                                                    [(lam cto_cred_386
                                                                    [(lam cto_cpair_387
                                                                    [(lam cto_ctag_388
                                                                    [(lam cto_isscr_394
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_394
                                                                    (delay
                                                                    [(lam cto_cflds_389
                                                                    [(lam cto_hash_390
                                                                    [(lam cto_hashe_395
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_395
                                                                    (delay
                                                                    [(lam cto_acc1_391
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc1_391])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_379
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_390
                                                                    MARKET_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_389]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_387]])
                                                                    (delay
                                                                    [(lam cto_tail_392
                                                                    [cto_self_377
                                                                    cto_tail_392
                                                                    cto_acc_379])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_378]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_388
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_387]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_386]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_385]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_384]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_383]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_382]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_378]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_378]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_421]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_420]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_419]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_425]])
                                                                    [(builtin unConstrData)
                                                                    MARKET_CONTEXT]]])
                                                                    [(lam y_345_int_347
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_345_int_347])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_334_int_337
                                                                    [(lam y_335_int_338
                                                                    [(builtin subtractInteger)
                                                                    x_334_int_337
                                                                    y_335_int_338])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]])
                                                                    [(lam x_324_int_327
                                                                    [(lam y_325_int_328
                                                                    [(builtin subtractInteger)
                                                                    x_324_int_327
                                                                    y_325_int_328])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MARKET_REDEEMER]]]]]])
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
                                                                    MARKET_DATUM]]]]]]]]])]))]))]))]))
                                                                    (delay
                                                                    (error))]))]))]))]))]))
                                                 [(builtin bData)
                                                   (con bytestring #0123456789abcdef0123456789abcdef0123456789abcdef01234567)]])
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe33333333)]])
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