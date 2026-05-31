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
                                               [(lam WS_JUNIOR_EQUITY
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_343
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_343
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
                                                                    [(lam y_9_int_13
                                                                    [(lam eq_result_14
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_14
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_8_int_12
                                                                    y_9_int_13]])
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
                                                                    [(lam WS_NEW_SR_SUPPLY
                                                                    [(lam WS_NEW_JR_SUPPLY_uw_33
                                                                    [(lam WS_EXPECTED_SR_MINT_uw_35
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_403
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
                                                                    [(lam pair_441
                                                                    [(lam txfields_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
                                                                    [(lam ash_outs_d_405
                                                                    [(lam ash_outs_l_406
                                                                    [(lam ash_out_407
                                                                    [(lam pair_430
                                                                    [(lam ash_out_fields_408
                                                                    [(lam ash_addr_409
                                                                    [(lam ash_addr_pair_410
                                                                    [(lam ash_addr_fields_411
                                                                    [(lam ash_pc_412
                                                                    [(lam ash_pc_pair_413
                                                                    [(lam ash_pc_tag_414
                                                                    [(lam ash_is_script_417
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_417
                                                                    (delay
                                                                    [(lam ash_pc_fields_415
                                                                    [(lam ash_hash_416
                                                                    [(lam ash_hash_eq_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_418
                                                                    (delay
                                                                    [(lam adatum_f_463
                                                                    [(lam adatum_f_464
                                                                    [(lam adatum_f_465
                                                                    [(lam adatum_nil_452
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_l_472
                                                                    [(lam adatum_l_473
                                                                    [(lam adatum_exp_455
                                                                    [(lam pair_493
                                                                    [(lam txfields_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam outputs_d_444
                                                                    [(lam outputs_l_445
                                                                    [(lam txout_446
                                                                    [(lam pair_482
                                                                    [(lam outfields_447
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam outdatum_448
                                                                    [(lam dpair_449
                                                                    [(lam dfields_450
                                                                    [(lam adatum_451
                                                                    [(lam eq_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_456
                                                                    (delay
                                                                    [(lam WS_ACTUAL_BALANCE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_612
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_BALANCE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_666
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_666
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_SR_MINT
                                                                    WS_EXPECTED_SR_MINT_uw_35]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_JR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_720
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_JR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_683
                                                                    [(lam lookup_fn_703
                                                                    [lookup_fn_703
                                                                    voa_outer_p_683])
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
                                                                    (lam lookup_lst_704
                                                                    [(lam lookup_empty_705
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_705
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_706
                                                                    [(lam lookup_key_707
                                                                    [(lam lookup_match_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_708
                                                                    (delay
                                                                    [(lam voa_inner_m_684
                                                                    [(lam voa_inner_p_685
                                                                    [(lam lookup_fn_689
                                                                    [lookup_fn_689
                                                                    voa_inner_p_685])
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
                                                                    (lam lookup_lst_690
                                                                    [(lam lookup_empty_691
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_691
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_692
                                                                    [(lam lookup_key_693
                                                                    [(lam lookup_match_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_694
                                                                    (delay
                                                                    [(lam voa_amount_d_686
                                                                    [(builtin unIData)
                                                                    voa_amount_d_686])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_692]])
                                                                    (delay
                                                                    [(lam lookup_tail_695
                                                                    [lookup_self
                                                                    lookup_tail_695])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_690]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_693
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_692]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_690]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_690]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_706]])
                                                                    (delay
                                                                    [(lam lookup_tail_709
                                                                    [lookup_self
                                                                    lookup_tail_709])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_704]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_707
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
                                                                    lookup_head_p_706]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_704]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_704]]))]])
                                                                    [(lam pair_680
                                                                    [(lam txfields_670
                                                                    [(lam tl_671
                                                                    [(lam tl_672
                                                                    [(lam tl_673
                                                                    [(lam tl_674
                                                                    [(lam vom_mint_d_667
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_667])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_674]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_673]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_672]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_671]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_670]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_680]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_629
                                                                    [(lam lookup_fn_649
                                                                    [lookup_fn_649
                                                                    voa_outer_p_629])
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
                                                                    (lam lookup_lst_650
                                                                    [(lam lookup_empty_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_651
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_652
                                                                    [(lam lookup_key_653
                                                                    [(lam lookup_match_654
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_654
                                                                    (delay
                                                                    [(lam voa_inner_m_630
                                                                    [(lam voa_inner_p_631
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    voa_inner_p_631])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_amount_d_632
                                                                    [(builtin unIData)
                                                                    voa_amount_d_632])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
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
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_630]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_652]])
                                                                    (delay
                                                                    [(lam lookup_tail_655
                                                                    [lookup_self
                                                                    lookup_tail_655])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_650]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_653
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
                                                                    lookup_head_p_652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_650]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_650]]))]])
                                                                    [(lam pair_626
                                                                    [(lam txfields_616
                                                                    [(lam tl_617
                                                                    [(lam tl_618
                                                                    [(lam tl_619
                                                                    [(lam tl_620
                                                                    [(lam vom_mint_d_613
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_613])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_620]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_619]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_617]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_626]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_521
                                                                    [(lam sov_name_b_522
                                                                    [(lam pair_605
                                                                    [(lam txfields_599
                                                                    [(lam tl_600
                                                                    [(lam tl_601
                                                                    [(lam sov_outs_d_513
                                                                    [(lam sov_outs_l_514
                                                                    [(lam sov_walker_515
                                                                    [sov_walker_515
                                                                    sov_outs_l_514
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
                                                                    (lam sov_self_516
                                                                    (lam sov_lst_517
                                                                    (lam sov_acc_518
                                                                    [(lam sov_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_537
                                                                    (delay
                                                                    sov_acc_518)
                                                                    (delay
                                                                    [(lam sov_head_523
                                                                    [(lam pair_594
                                                                    [(lam sov_toflds_524
                                                                    [(lam sov_addr_525
                                                                    [(lam pair_590
                                                                    [(lam sov_aflds_526
                                                                    [(lam sov_cred_527
                                                                    [(lam sov_cpair_528
                                                                    [(lam sov_ctag_529
                                                                    [(lam sov_isscr_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_538
                                                                    (delay
                                                                    [(lam sov_cflds_530
                                                                    [(lam sov_ahash_531
                                                                    [(lam sov_hashe_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_539
                                                                    (delay
                                                                    [(lam tl_580
                                                                    [(lam sov_val_532
                                                                    [(lam sov_outer_533
                                                                    [(lam sov_amt_534
                                                                    [(lam sov_acc1_535
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc1_535])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_518
                                                                    sov_amt_534]])
                                                                    [(lam lookup_fn_566
                                                                    [lookup_fn_566
                                                                    sov_outer_533])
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
                                                                    (lam lookup_lst_567
                                                                    [(lam lookup_empty_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_568
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_569
                                                                    [(lam lookup_key_570
                                                                    [(lam lookup_match_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_571
                                                                    (delay
                                                                    [(lam voa_inner_m_547
                                                                    [(lam voa_inner_p_548
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    voa_inner_p_548])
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
                                                                    [(lam voa_amount_d_549
                                                                    [(builtin unIData)
                                                                    voa_amount_d_549])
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
                                                                    sov_name_b_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_547]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_569]])
                                                                    (delay
                                                                    [(lam lookup_tail_572
                                                                    [lookup_self
                                                                    lookup_tail_572])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_567]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_570
                                                                    sov_policy_b_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_569]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_567]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_567]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_532]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_524]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_531
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_528]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_529
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_528]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_527]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_524]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_517]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_517]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_605]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_451
                                                                    adatum_exp_455]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_450]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_449]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_482]])
                                                                    [(builtin unConstrData)
                                                                    txout_446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_445]])
                                                                    [(builtin unListData)
                                                                    outputs_d_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_493]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_473]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_472]])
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
                                                                    adatum_l_471]])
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
                                                                    adatum_l_470]])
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
                                                                    adatum_l_469]])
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
                                                                    adatum_l_468]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_463
                                                                    adatum_l_467]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_464
                                                                    adatum_l_466]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_465
                                                                    adatum_nil_452]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_JR_SUPPLY_uw_33]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SR_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_416
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_415]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_413]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_414
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_410]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_407]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_406]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_435]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_441]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_396
                                                                    [(lam txfields_390
                                                                    [(lam tl_391
                                                                    [(lam tl_392
                                                                    [(lam cto_outs_d_345
                                                                    [(lam cto_outs_l_346
                                                                    [(lam cto_walker_347
                                                                    [cto_walker_347
                                                                    cto_outs_l_346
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
                                                                    (lam cto_self_348
                                                                    (lam cto_lst_349
                                                                    (lam cto_acc_350
                                                                    [(lam cto_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_364
                                                                    (delay
                                                                    cto_acc_350)
                                                                    (delay
                                                                    [(lam cto_head_353
                                                                    [(lam pair_385
                                                                    [(lam cto_toflds_354
                                                                    [(lam cto_addr_355
                                                                    [(lam pair_381
                                                                    [(lam cto_aflds_356
                                                                    [(lam cto_cred_357
                                                                    [(lam cto_cpair_358
                                                                    [(lam cto_ctag_359
                                                                    [(lam cto_isscr_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_365
                                                                    (delay
                                                                    [(lam cto_cflds_360
                                                                    [(lam cto_hash_361
                                                                    [(lam cto_hashe_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_366
                                                                    (delay
                                                                    [(lam cto_acc1_362
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc1_362])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_350
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_361
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_360]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_358]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_359
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_358]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_381]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_355]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_385]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_349]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_396]])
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
                                                                    [(lam x_26_int_29
                                                                    [(lam y_27_int_30
                                                                    [(builtin addInteger)
                                                                    x_26_int_29
                                                                    y_27_int_30])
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
                                                                    [(lam x_18_int_21
                                                                    [(lam y_19_int_22
                                                                    [(builtin addInteger)
                                                                    x_18_int_21
                                                                    y_19_int_22])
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
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_338
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_338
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
                                                                  [(lam x_37_int_41
                                                                    [(lam gt_result_42
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_42
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_37_int_41]])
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
                                                                    [(lam x_44_int_48
                                                                    [(lam y_45_int_49
                                                                    [(builtin lessThanInteger)
                                                                    y_45_int_49
                                                                    x_44_int_48])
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_52_int_56
                                                                    [(lam y_53_int_57
                                                                    [(lam lt_result_58
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lt_result_58
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    x_52_int_56
                                                                    y_53_int_57]])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_61_int_65
                                                                    [(lam y_62_int_66
                                                                    [(lam eq_result_67
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_67
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_61_int_65
                                                                    y_62_int_66]])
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
                                                                    [(lam WS_NEW_SR_SUPPLY
                                                                    [(lam WS_NEW_JR_SUPPLY_uw_107
                                                                    [(lam WS_EXPECTED_SR_MINT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_403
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
                                                                    [(lam pair_441
                                                                    [(lam txfields_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
                                                                    [(lam ash_outs_d_405
                                                                    [(lam ash_outs_l_406
                                                                    [(lam ash_out_407
                                                                    [(lam pair_430
                                                                    [(lam ash_out_fields_408
                                                                    [(lam ash_addr_409
                                                                    [(lam ash_addr_pair_410
                                                                    [(lam ash_addr_fields_411
                                                                    [(lam ash_pc_412
                                                                    [(lam ash_pc_pair_413
                                                                    [(lam ash_pc_tag_414
                                                                    [(lam ash_is_script_417
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_417
                                                                    (delay
                                                                    [(lam ash_pc_fields_415
                                                                    [(lam ash_hash_416
                                                                    [(lam ash_hash_eq_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_418
                                                                    (delay
                                                                    [(lam adatum_f_463
                                                                    [(lam adatum_f_464
                                                                    [(lam adatum_f_465
                                                                    [(lam adatum_nil_452
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_l_472
                                                                    [(lam adatum_l_473
                                                                    [(lam adatum_exp_455
                                                                    [(lam pair_493
                                                                    [(lam txfields_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam outputs_d_444
                                                                    [(lam outputs_l_445
                                                                    [(lam txout_446
                                                                    [(lam pair_482
                                                                    [(lam outfields_447
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam outdatum_448
                                                                    [(lam dpair_449
                                                                    [(lam dfields_450
                                                                    [(lam adatum_451
                                                                    [(lam eq_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_456
                                                                    (delay
                                                                    [(lam WS_ACTUAL_BALANCE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_612
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_BALANCE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_666
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_666
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_SR_MINT
                                                                    WS_EXPECTED_SR_MINT]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_JR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_720
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_JR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_683
                                                                    [(lam lookup_fn_703
                                                                    [lookup_fn_703
                                                                    voa_outer_p_683])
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
                                                                    (lam lookup_lst_704
                                                                    [(lam lookup_empty_705
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_705
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_706
                                                                    [(lam lookup_key_707
                                                                    [(lam lookup_match_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_708
                                                                    (delay
                                                                    [(lam voa_inner_m_684
                                                                    [(lam voa_inner_p_685
                                                                    [(lam lookup_fn_689
                                                                    [lookup_fn_689
                                                                    voa_inner_p_685])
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
                                                                    (lam lookup_lst_690
                                                                    [(lam lookup_empty_691
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_691
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_692
                                                                    [(lam lookup_key_693
                                                                    [(lam lookup_match_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_694
                                                                    (delay
                                                                    [(lam voa_amount_d_686
                                                                    [(builtin unIData)
                                                                    voa_amount_d_686])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_692]])
                                                                    (delay
                                                                    [(lam lookup_tail_695
                                                                    [lookup_self
                                                                    lookup_tail_695])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_690]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_693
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_692]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_690]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_690]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_706]])
                                                                    (delay
                                                                    [(lam lookup_tail_709
                                                                    [lookup_self
                                                                    lookup_tail_709])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_704]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_707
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
                                                                    lookup_head_p_706]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_704]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_704]]))]])
                                                                    [(lam pair_680
                                                                    [(lam txfields_670
                                                                    [(lam tl_671
                                                                    [(lam tl_672
                                                                    [(lam tl_673
                                                                    [(lam tl_674
                                                                    [(lam vom_mint_d_667
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_667])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_674]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_673]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_672]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_671]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_670]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_680]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_629
                                                                    [(lam lookup_fn_649
                                                                    [lookup_fn_649
                                                                    voa_outer_p_629])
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
                                                                    (lam lookup_lst_650
                                                                    [(lam lookup_empty_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_651
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_652
                                                                    [(lam lookup_key_653
                                                                    [(lam lookup_match_654
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_654
                                                                    (delay
                                                                    [(lam voa_inner_m_630
                                                                    [(lam voa_inner_p_631
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    voa_inner_p_631])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_amount_d_632
                                                                    [(builtin unIData)
                                                                    voa_amount_d_632])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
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
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_630]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_652]])
                                                                    (delay
                                                                    [(lam lookup_tail_655
                                                                    [lookup_self
                                                                    lookup_tail_655])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_650]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_653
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
                                                                    lookup_head_p_652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_650]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_650]]))]])
                                                                    [(lam pair_626
                                                                    [(lam txfields_616
                                                                    [(lam tl_617
                                                                    [(lam tl_618
                                                                    [(lam tl_619
                                                                    [(lam tl_620
                                                                    [(lam vom_mint_d_613
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_613])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_620]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_619]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_617]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_626]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_521
                                                                    [(lam sov_name_b_522
                                                                    [(lam pair_605
                                                                    [(lam txfields_599
                                                                    [(lam tl_600
                                                                    [(lam tl_601
                                                                    [(lam sov_outs_d_513
                                                                    [(lam sov_outs_l_514
                                                                    [(lam sov_walker_515
                                                                    [sov_walker_515
                                                                    sov_outs_l_514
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
                                                                    (lam sov_self_516
                                                                    (lam sov_lst_517
                                                                    (lam sov_acc_518
                                                                    [(lam sov_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_537
                                                                    (delay
                                                                    sov_acc_518)
                                                                    (delay
                                                                    [(lam sov_head_523
                                                                    [(lam pair_594
                                                                    [(lam sov_toflds_524
                                                                    [(lam sov_addr_525
                                                                    [(lam pair_590
                                                                    [(lam sov_aflds_526
                                                                    [(lam sov_cred_527
                                                                    [(lam sov_cpair_528
                                                                    [(lam sov_ctag_529
                                                                    [(lam sov_isscr_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_538
                                                                    (delay
                                                                    [(lam sov_cflds_530
                                                                    [(lam sov_ahash_531
                                                                    [(lam sov_hashe_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_539
                                                                    (delay
                                                                    [(lam tl_580
                                                                    [(lam sov_val_532
                                                                    [(lam sov_outer_533
                                                                    [(lam sov_amt_534
                                                                    [(lam sov_acc1_535
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc1_535])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_518
                                                                    sov_amt_534]])
                                                                    [(lam lookup_fn_566
                                                                    [lookup_fn_566
                                                                    sov_outer_533])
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
                                                                    (lam lookup_lst_567
                                                                    [(lam lookup_empty_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_568
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_569
                                                                    [(lam lookup_key_570
                                                                    [(lam lookup_match_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_571
                                                                    (delay
                                                                    [(lam voa_inner_m_547
                                                                    [(lam voa_inner_p_548
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    voa_inner_p_548])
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
                                                                    [(lam voa_amount_d_549
                                                                    [(builtin unIData)
                                                                    voa_amount_d_549])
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
                                                                    sov_name_b_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_547]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_569]])
                                                                    (delay
                                                                    [(lam lookup_tail_572
                                                                    [lookup_self
                                                                    lookup_tail_572])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_567]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_570
                                                                    sov_policy_b_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_569]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_567]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_567]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_532]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_524]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_531
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_528]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_529
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_528]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_527]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_524]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_517]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_517]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_605]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_451
                                                                    adatum_exp_455]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_450]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_449]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_482]])
                                                                    [(builtin unConstrData)
                                                                    txout_446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_445]])
                                                                    [(builtin unListData)
                                                                    outputs_d_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_493]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_473]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_472]])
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
                                                                    adatum_l_471]])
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
                                                                    adatum_l_470]])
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
                                                                    adatum_l_469]])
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
                                                                    adatum_l_468]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_463
                                                                    adatum_l_467]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_464
                                                                    adatum_l_466]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_465
                                                                    adatum_nil_452]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_JR_SUPPLY_uw_107]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SR_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_416
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_415]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_413]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_414
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_410]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_407]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_406]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_435]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_441]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_396
                                                                    [(lam txfields_390
                                                                    [(lam tl_391
                                                                    [(lam tl_392
                                                                    [(lam cto_outs_d_345
                                                                    [(lam cto_outs_l_346
                                                                    [(lam cto_walker_347
                                                                    [cto_walker_347
                                                                    cto_outs_l_346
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
                                                                    (lam cto_self_348
                                                                    (lam cto_lst_349
                                                                    (lam cto_acc_350
                                                                    [(lam cto_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_364
                                                                    (delay
                                                                    cto_acc_350)
                                                                    (delay
                                                                    [(lam cto_head_353
                                                                    [(lam pair_385
                                                                    [(lam cto_toflds_354
                                                                    [(lam cto_addr_355
                                                                    [(lam pair_381
                                                                    [(lam cto_aflds_356
                                                                    [(lam cto_cred_357
                                                                    [(lam cto_cpair_358
                                                                    [(lam cto_ctag_359
                                                                    [(lam cto_isscr_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_365
                                                                    (delay
                                                                    [(lam cto_cflds_360
                                                                    [(lam cto_hash_361
                                                                    [(lam cto_hashe_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_366
                                                                    (delay
                                                                    [(lam cto_acc1_362
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc1_362])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_350
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_361
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_360]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_358]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_359
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_358]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_381]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_355]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_385]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_349]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_396]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam y_111_int_113
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_111_int_113])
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
                                                                    [(lam x_100_int_103
                                                                    [(lam y_101_int_104
                                                                    [(builtin subtractInteger)
                                                                    x_100_int_103
                                                                    y_101_int_104])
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
                                                                    [(lam x_92_int_95
                                                                    [(lam y_93_int_96
                                                                    [(builtin subtractInteger)
                                                                    x_92_int_95
                                                                    y_93_int_96])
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
                                                                    (delay
                                                                    [(lam WS_CROSS_LHS
                                                                    [(lam WS_CROSS_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_90
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_90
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
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SR_SUPPLY
                                                                    [(lam WS_NEW_JR_SUPPLY_uw_107
                                                                    [(lam WS_EXPECTED_SR_MINT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_403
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
                                                                    [(lam pair_441
                                                                    [(lam txfields_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
                                                                    [(lam ash_outs_d_405
                                                                    [(lam ash_outs_l_406
                                                                    [(lam ash_out_407
                                                                    [(lam pair_430
                                                                    [(lam ash_out_fields_408
                                                                    [(lam ash_addr_409
                                                                    [(lam ash_addr_pair_410
                                                                    [(lam ash_addr_fields_411
                                                                    [(lam ash_pc_412
                                                                    [(lam ash_pc_pair_413
                                                                    [(lam ash_pc_tag_414
                                                                    [(lam ash_is_script_417
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_417
                                                                    (delay
                                                                    [(lam ash_pc_fields_415
                                                                    [(lam ash_hash_416
                                                                    [(lam ash_hash_eq_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_418
                                                                    (delay
                                                                    [(lam adatum_f_463
                                                                    [(lam adatum_f_464
                                                                    [(lam adatum_f_465
                                                                    [(lam adatum_nil_452
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_l_472
                                                                    [(lam adatum_l_473
                                                                    [(lam adatum_exp_455
                                                                    [(lam pair_493
                                                                    [(lam txfields_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam outputs_d_444
                                                                    [(lam outputs_l_445
                                                                    [(lam txout_446
                                                                    [(lam pair_482
                                                                    [(lam outfields_447
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam outdatum_448
                                                                    [(lam dpair_449
                                                                    [(lam dfields_450
                                                                    [(lam adatum_451
                                                                    [(lam eq_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_456
                                                                    (delay
                                                                    [(lam WS_ACTUAL_BALANCE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_612
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_BALANCE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_666
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_666
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_SR_MINT
                                                                    WS_EXPECTED_SR_MINT]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_JR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_720
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_JR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_683
                                                                    [(lam lookup_fn_703
                                                                    [lookup_fn_703
                                                                    voa_outer_p_683])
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
                                                                    (lam lookup_lst_704
                                                                    [(lam lookup_empty_705
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_705
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_706
                                                                    [(lam lookup_key_707
                                                                    [(lam lookup_match_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_708
                                                                    (delay
                                                                    [(lam voa_inner_m_684
                                                                    [(lam voa_inner_p_685
                                                                    [(lam lookup_fn_689
                                                                    [lookup_fn_689
                                                                    voa_inner_p_685])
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
                                                                    (lam lookup_lst_690
                                                                    [(lam lookup_empty_691
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_691
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_692
                                                                    [(lam lookup_key_693
                                                                    [(lam lookup_match_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_694
                                                                    (delay
                                                                    [(lam voa_amount_d_686
                                                                    [(builtin unIData)
                                                                    voa_amount_d_686])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_692]])
                                                                    (delay
                                                                    [(lam lookup_tail_695
                                                                    [lookup_self
                                                                    lookup_tail_695])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_690]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_693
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_692]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_690]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_690]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_706]])
                                                                    (delay
                                                                    [(lam lookup_tail_709
                                                                    [lookup_self
                                                                    lookup_tail_709])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_704]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_707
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
                                                                    lookup_head_p_706]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_704]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_704]]))]])
                                                                    [(lam pair_680
                                                                    [(lam txfields_670
                                                                    [(lam tl_671
                                                                    [(lam tl_672
                                                                    [(lam tl_673
                                                                    [(lam tl_674
                                                                    [(lam vom_mint_d_667
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_667])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_674]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_673]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_672]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_671]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_670]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_680]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_629
                                                                    [(lam lookup_fn_649
                                                                    [lookup_fn_649
                                                                    voa_outer_p_629])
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
                                                                    (lam lookup_lst_650
                                                                    [(lam lookup_empty_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_651
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_652
                                                                    [(lam lookup_key_653
                                                                    [(lam lookup_match_654
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_654
                                                                    (delay
                                                                    [(lam voa_inner_m_630
                                                                    [(lam voa_inner_p_631
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    voa_inner_p_631])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_amount_d_632
                                                                    [(builtin unIData)
                                                                    voa_amount_d_632])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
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
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_630]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_652]])
                                                                    (delay
                                                                    [(lam lookup_tail_655
                                                                    [lookup_self
                                                                    lookup_tail_655])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_650]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_653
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
                                                                    lookup_head_p_652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_650]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_650]]))]])
                                                                    [(lam pair_626
                                                                    [(lam txfields_616
                                                                    [(lam tl_617
                                                                    [(lam tl_618
                                                                    [(lam tl_619
                                                                    [(lam tl_620
                                                                    [(lam vom_mint_d_613
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_613])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_620]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_619]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_617]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_626]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_521
                                                                    [(lam sov_name_b_522
                                                                    [(lam pair_605
                                                                    [(lam txfields_599
                                                                    [(lam tl_600
                                                                    [(lam tl_601
                                                                    [(lam sov_outs_d_513
                                                                    [(lam sov_outs_l_514
                                                                    [(lam sov_walker_515
                                                                    [sov_walker_515
                                                                    sov_outs_l_514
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
                                                                    (lam sov_self_516
                                                                    (lam sov_lst_517
                                                                    (lam sov_acc_518
                                                                    [(lam sov_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_537
                                                                    (delay
                                                                    sov_acc_518)
                                                                    (delay
                                                                    [(lam sov_head_523
                                                                    [(lam pair_594
                                                                    [(lam sov_toflds_524
                                                                    [(lam sov_addr_525
                                                                    [(lam pair_590
                                                                    [(lam sov_aflds_526
                                                                    [(lam sov_cred_527
                                                                    [(lam sov_cpair_528
                                                                    [(lam sov_ctag_529
                                                                    [(lam sov_isscr_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_538
                                                                    (delay
                                                                    [(lam sov_cflds_530
                                                                    [(lam sov_ahash_531
                                                                    [(lam sov_hashe_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_539
                                                                    (delay
                                                                    [(lam tl_580
                                                                    [(lam sov_val_532
                                                                    [(lam sov_outer_533
                                                                    [(lam sov_amt_534
                                                                    [(lam sov_acc1_535
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc1_535])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_518
                                                                    sov_amt_534]])
                                                                    [(lam lookup_fn_566
                                                                    [lookup_fn_566
                                                                    sov_outer_533])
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
                                                                    (lam lookup_lst_567
                                                                    [(lam lookup_empty_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_568
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_569
                                                                    [(lam lookup_key_570
                                                                    [(lam lookup_match_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_571
                                                                    (delay
                                                                    [(lam voa_inner_m_547
                                                                    [(lam voa_inner_p_548
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    voa_inner_p_548])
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
                                                                    [(lam voa_amount_d_549
                                                                    [(builtin unIData)
                                                                    voa_amount_d_549])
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
                                                                    sov_name_b_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_547]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_569]])
                                                                    (delay
                                                                    [(lam lookup_tail_572
                                                                    [lookup_self
                                                                    lookup_tail_572])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_567]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_570
                                                                    sov_policy_b_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_569]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_567]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_567]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_532]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_524]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_531
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_528]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_529
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_528]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_527]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_524]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_517]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_517]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_605]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_451
                                                                    adatum_exp_455]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_450]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_449]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_482]])
                                                                    [(builtin unConstrData)
                                                                    txout_446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_445]])
                                                                    [(builtin unListData)
                                                                    outputs_d_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_493]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_473]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_472]])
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
                                                                    adatum_l_471]])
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
                                                                    adatum_l_470]])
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
                                                                    adatum_l_469]])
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
                                                                    adatum_l_468]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_463
                                                                    adatum_l_467]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_464
                                                                    adatum_l_466]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_465
                                                                    adatum_nil_452]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_JR_SUPPLY_uw_107]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SR_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_416
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_415]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_413]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_414
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_410]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_407]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_406]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_435]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_441]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_396
                                                                    [(lam txfields_390
                                                                    [(lam tl_391
                                                                    [(lam tl_392
                                                                    [(lam cto_outs_d_345
                                                                    [(lam cto_outs_l_346
                                                                    [(lam cto_walker_347
                                                                    [cto_walker_347
                                                                    cto_outs_l_346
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
                                                                    (lam cto_self_348
                                                                    (lam cto_lst_349
                                                                    (lam cto_acc_350
                                                                    [(lam cto_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_364
                                                                    (delay
                                                                    cto_acc_350)
                                                                    (delay
                                                                    [(lam cto_head_353
                                                                    [(lam pair_385
                                                                    [(lam cto_toflds_354
                                                                    [(lam cto_addr_355
                                                                    [(lam pair_381
                                                                    [(lam cto_aflds_356
                                                                    [(lam cto_cred_357
                                                                    [(lam cto_cpair_358
                                                                    [(lam cto_ctag_359
                                                                    [(lam cto_isscr_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_365
                                                                    (delay
                                                                    [(lam cto_cflds_360
                                                                    [(lam cto_hash_361
                                                                    [(lam cto_hashe_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_366
                                                                    (delay
                                                                    [(lam cto_acc1_362
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc1_362])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_350
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_361
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_360]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_358]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_359
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_358]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_381]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_355]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_385]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_349]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_396]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam y_111_int_113
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_111_int_113])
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
                                                                    [(lam x_100_int_103
                                                                    [(lam y_101_int_104
                                                                    [(builtin subtractInteger)
                                                                    x_100_int_103
                                                                    y_101_int_104])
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
                                                                    [(lam x_92_int_95
                                                                    [(lam y_93_int_96
                                                                    [(builtin subtractInteger)
                                                                    x_92_int_95
                                                                    y_93_int_96])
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
                                                                    POOL_REDEEMER]]]]]]])
                                                                    [(lam x_71_int_74
                                                                    [(lam y_72_int_75
                                                                    [(builtin multiplyInteger)
                                                                    x_71_int_74
                                                                    y_72_int_75])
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
                                                                    POOL_REDEEMER]]]]]]]])]))]))]))
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam cc_unwrapped_333
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_333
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
                                                                    [(lam x_115_int_119
                                                                    [(lam gt_result_120
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_120
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_115_int_119]])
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
                                                                    [(lam x_122_int_126
                                                                    [(lam gt_result_127
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_127
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_122_int_126]])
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
                                                                    [(lam x_129_int_133
                                                                    [(builtin equalsInteger)
                                                                    x_129_int_133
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_135_int_139
                                                                    [(lam y_136_int_140
                                                                    [(lam eq_result_141
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_141
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_135_int_139
                                                                    y_136_int_140]])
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
                                                                    [(lam WS_NEW_SR_SUPPLY_uw_176
                                                                    [(lam WS_NEW_JR_SUPPLY
                                                                    [(lam WS_EXPECTED_JR_MINT_uw_186
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_403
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
                                                                    [(lam pair_441
                                                                    [(lam txfields_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
                                                                    [(lam ash_outs_d_405
                                                                    [(lam ash_outs_l_406
                                                                    [(lam ash_out_407
                                                                    [(lam pair_430
                                                                    [(lam ash_out_fields_408
                                                                    [(lam ash_addr_409
                                                                    [(lam ash_addr_pair_410
                                                                    [(lam ash_addr_fields_411
                                                                    [(lam ash_pc_412
                                                                    [(lam ash_pc_pair_413
                                                                    [(lam ash_pc_tag_414
                                                                    [(lam ash_is_script_417
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_417
                                                                    (delay
                                                                    [(lam ash_pc_fields_415
                                                                    [(lam ash_hash_416
                                                                    [(lam ash_hash_eq_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_418
                                                                    (delay
                                                                    [(lam adatum_f_463
                                                                    [(lam adatum_f_464
                                                                    [(lam adatum_f_465
                                                                    [(lam adatum_nil_452
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_l_472
                                                                    [(lam adatum_l_473
                                                                    [(lam adatum_exp_455
                                                                    [(lam pair_493
                                                                    [(lam txfields_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam outputs_d_444
                                                                    [(lam outputs_l_445
                                                                    [(lam txout_446
                                                                    [(lam pair_482
                                                                    [(lam outfields_447
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam outdatum_448
                                                                    [(lam dpair_449
                                                                    [(lam dfields_450
                                                                    [(lam adatum_451
                                                                    [(lam eq_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_456
                                                                    (delay
                                                                    [(lam WS_ACTUAL_BALANCE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_612
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_BALANCE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_666
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_666
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_SR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_JR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_720
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_JR_MINT
                                                                    WS_EXPECTED_JR_MINT_uw_186]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_683
                                                                    [(lam lookup_fn_703
                                                                    [lookup_fn_703
                                                                    voa_outer_p_683])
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
                                                                    (lam lookup_lst_704
                                                                    [(lam lookup_empty_705
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_705
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_706
                                                                    [(lam lookup_key_707
                                                                    [(lam lookup_match_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_708
                                                                    (delay
                                                                    [(lam voa_inner_m_684
                                                                    [(lam voa_inner_p_685
                                                                    [(lam lookup_fn_689
                                                                    [lookup_fn_689
                                                                    voa_inner_p_685])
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
                                                                    (lam lookup_lst_690
                                                                    [(lam lookup_empty_691
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_691
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_692
                                                                    [(lam lookup_key_693
                                                                    [(lam lookup_match_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_694
                                                                    (delay
                                                                    [(lam voa_amount_d_686
                                                                    [(builtin unIData)
                                                                    voa_amount_d_686])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_692]])
                                                                    (delay
                                                                    [(lam lookup_tail_695
                                                                    [lookup_self
                                                                    lookup_tail_695])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_690]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_693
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_692]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_690]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_690]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_706]])
                                                                    (delay
                                                                    [(lam lookup_tail_709
                                                                    [lookup_self
                                                                    lookup_tail_709])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_704]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_707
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
                                                                    lookup_head_p_706]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_704]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_704]]))]])
                                                                    [(lam pair_680
                                                                    [(lam txfields_670
                                                                    [(lam tl_671
                                                                    [(lam tl_672
                                                                    [(lam tl_673
                                                                    [(lam tl_674
                                                                    [(lam vom_mint_d_667
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_667])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_674]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_673]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_672]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_671]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_670]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_680]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_629
                                                                    [(lam lookup_fn_649
                                                                    [lookup_fn_649
                                                                    voa_outer_p_629])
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
                                                                    (lam lookup_lst_650
                                                                    [(lam lookup_empty_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_651
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_652
                                                                    [(lam lookup_key_653
                                                                    [(lam lookup_match_654
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_654
                                                                    (delay
                                                                    [(lam voa_inner_m_630
                                                                    [(lam voa_inner_p_631
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    voa_inner_p_631])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_amount_d_632
                                                                    [(builtin unIData)
                                                                    voa_amount_d_632])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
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
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_630]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_652]])
                                                                    (delay
                                                                    [(lam lookup_tail_655
                                                                    [lookup_self
                                                                    lookup_tail_655])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_650]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_653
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
                                                                    lookup_head_p_652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_650]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_650]]))]])
                                                                    [(lam pair_626
                                                                    [(lam txfields_616
                                                                    [(lam tl_617
                                                                    [(lam tl_618
                                                                    [(lam tl_619
                                                                    [(lam tl_620
                                                                    [(lam vom_mint_d_613
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_613])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_620]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_619]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_617]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_626]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_521
                                                                    [(lam sov_name_b_522
                                                                    [(lam pair_605
                                                                    [(lam txfields_599
                                                                    [(lam tl_600
                                                                    [(lam tl_601
                                                                    [(lam sov_outs_d_513
                                                                    [(lam sov_outs_l_514
                                                                    [(lam sov_walker_515
                                                                    [sov_walker_515
                                                                    sov_outs_l_514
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
                                                                    (lam sov_self_516
                                                                    (lam sov_lst_517
                                                                    (lam sov_acc_518
                                                                    [(lam sov_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_537
                                                                    (delay
                                                                    sov_acc_518)
                                                                    (delay
                                                                    [(lam sov_head_523
                                                                    [(lam pair_594
                                                                    [(lam sov_toflds_524
                                                                    [(lam sov_addr_525
                                                                    [(lam pair_590
                                                                    [(lam sov_aflds_526
                                                                    [(lam sov_cred_527
                                                                    [(lam sov_cpair_528
                                                                    [(lam sov_ctag_529
                                                                    [(lam sov_isscr_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_538
                                                                    (delay
                                                                    [(lam sov_cflds_530
                                                                    [(lam sov_ahash_531
                                                                    [(lam sov_hashe_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_539
                                                                    (delay
                                                                    [(lam tl_580
                                                                    [(lam sov_val_532
                                                                    [(lam sov_outer_533
                                                                    [(lam sov_amt_534
                                                                    [(lam sov_acc1_535
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc1_535])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_518
                                                                    sov_amt_534]])
                                                                    [(lam lookup_fn_566
                                                                    [lookup_fn_566
                                                                    sov_outer_533])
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
                                                                    (lam lookup_lst_567
                                                                    [(lam lookup_empty_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_568
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_569
                                                                    [(lam lookup_key_570
                                                                    [(lam lookup_match_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_571
                                                                    (delay
                                                                    [(lam voa_inner_m_547
                                                                    [(lam voa_inner_p_548
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    voa_inner_p_548])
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
                                                                    [(lam voa_amount_d_549
                                                                    [(builtin unIData)
                                                                    voa_amount_d_549])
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
                                                                    sov_name_b_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_547]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_569]])
                                                                    (delay
                                                                    [(lam lookup_tail_572
                                                                    [lookup_self
                                                                    lookup_tail_572])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_567]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_570
                                                                    sov_policy_b_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_569]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_567]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_567]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_532]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_524]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_531
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_528]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_529
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_528]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_527]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_524]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_517]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_517]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_605]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_451
                                                                    adatum_exp_455]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_450]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_449]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_482]])
                                                                    [(builtin unConstrData)
                                                                    txout_446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_445]])
                                                                    [(builtin unListData)
                                                                    outputs_d_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_493]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_473]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_472]])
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
                                                                    adatum_l_471]])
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
                                                                    adatum_l_470]])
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
                                                                    adatum_l_469]])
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
                                                                    adatum_l_468]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_463
                                                                    adatum_l_467]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_464
                                                                    adatum_l_466]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_465
                                                                    adatum_nil_452]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_JR_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SR_SUPPLY_uw_176]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_416
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_415]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_413]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_414
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_410]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_407]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_406]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_435]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_441]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_396
                                                                    [(lam txfields_390
                                                                    [(lam tl_391
                                                                    [(lam tl_392
                                                                    [(lam cto_outs_d_345
                                                                    [(lam cto_outs_l_346
                                                                    [(lam cto_walker_347
                                                                    [cto_walker_347
                                                                    cto_outs_l_346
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
                                                                    (lam cto_self_348
                                                                    (lam cto_lst_349
                                                                    (lam cto_acc_350
                                                                    [(lam cto_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_364
                                                                    (delay
                                                                    cto_acc_350)
                                                                    (delay
                                                                    [(lam cto_head_353
                                                                    [(lam pair_385
                                                                    [(lam cto_toflds_354
                                                                    [(lam cto_addr_355
                                                                    [(lam pair_381
                                                                    [(lam cto_aflds_356
                                                                    [(lam cto_cred_357
                                                                    [(lam cto_cpair_358
                                                                    [(lam cto_ctag_359
                                                                    [(lam cto_isscr_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_365
                                                                    (delay
                                                                    [(lam cto_cflds_360
                                                                    [(lam cto_hash_361
                                                                    [(lam cto_hashe_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_366
                                                                    (delay
                                                                    [(lam cto_acc1_362
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc1_362])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_350
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_361
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_360]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_358]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_359
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_358]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_381]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_355]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_385]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_349]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_396]])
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
                                                                    [(lam x_179_int_182
                                                                    [(lam y_180_int_183
                                                                    [(builtin addInteger)
                                                                    x_179_int_182
                                                                    y_180_int_183])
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
                                                                    [(lam x_169_int_172
                                                                    [(lam y_170_int_173
                                                                    [(builtin addInteger)
                                                                    x_169_int_172
                                                                    y_170_int_173])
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
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_148
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_148
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_JUNIOR_EQUITY]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_CROSS_LHS
                                                                    [(lam WS_CROSS_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_167
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_167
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
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SR_SUPPLY_uw_176
                                                                    [(lam WS_NEW_JR_SUPPLY
                                                                    [(lam WS_EXPECTED_JR_MINT_uw_186
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_403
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
                                                                    [(lam pair_441
                                                                    [(lam txfields_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
                                                                    [(lam ash_outs_d_405
                                                                    [(lam ash_outs_l_406
                                                                    [(lam ash_out_407
                                                                    [(lam pair_430
                                                                    [(lam ash_out_fields_408
                                                                    [(lam ash_addr_409
                                                                    [(lam ash_addr_pair_410
                                                                    [(lam ash_addr_fields_411
                                                                    [(lam ash_pc_412
                                                                    [(lam ash_pc_pair_413
                                                                    [(lam ash_pc_tag_414
                                                                    [(lam ash_is_script_417
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_417
                                                                    (delay
                                                                    [(lam ash_pc_fields_415
                                                                    [(lam ash_hash_416
                                                                    [(lam ash_hash_eq_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_418
                                                                    (delay
                                                                    [(lam adatum_f_463
                                                                    [(lam adatum_f_464
                                                                    [(lam adatum_f_465
                                                                    [(lam adatum_nil_452
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_l_472
                                                                    [(lam adatum_l_473
                                                                    [(lam adatum_exp_455
                                                                    [(lam pair_493
                                                                    [(lam txfields_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam outputs_d_444
                                                                    [(lam outputs_l_445
                                                                    [(lam txout_446
                                                                    [(lam pair_482
                                                                    [(lam outfields_447
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam outdatum_448
                                                                    [(lam dpair_449
                                                                    [(lam dfields_450
                                                                    [(lam adatum_451
                                                                    [(lam eq_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_456
                                                                    (delay
                                                                    [(lam WS_ACTUAL_BALANCE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_612
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_BALANCE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_666
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_666
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_SR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_JR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_720
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_JR_MINT
                                                                    WS_EXPECTED_JR_MINT_uw_186]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_683
                                                                    [(lam lookup_fn_703
                                                                    [lookup_fn_703
                                                                    voa_outer_p_683])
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
                                                                    (lam lookup_lst_704
                                                                    [(lam lookup_empty_705
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_705
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_706
                                                                    [(lam lookup_key_707
                                                                    [(lam lookup_match_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_708
                                                                    (delay
                                                                    [(lam voa_inner_m_684
                                                                    [(lam voa_inner_p_685
                                                                    [(lam lookup_fn_689
                                                                    [lookup_fn_689
                                                                    voa_inner_p_685])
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
                                                                    (lam lookup_lst_690
                                                                    [(lam lookup_empty_691
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_691
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_692
                                                                    [(lam lookup_key_693
                                                                    [(lam lookup_match_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_694
                                                                    (delay
                                                                    [(lam voa_amount_d_686
                                                                    [(builtin unIData)
                                                                    voa_amount_d_686])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_692]])
                                                                    (delay
                                                                    [(lam lookup_tail_695
                                                                    [lookup_self
                                                                    lookup_tail_695])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_690]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_693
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_692]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_690]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_690]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_706]])
                                                                    (delay
                                                                    [(lam lookup_tail_709
                                                                    [lookup_self
                                                                    lookup_tail_709])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_704]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_707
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
                                                                    lookup_head_p_706]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_704]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_704]]))]])
                                                                    [(lam pair_680
                                                                    [(lam txfields_670
                                                                    [(lam tl_671
                                                                    [(lam tl_672
                                                                    [(lam tl_673
                                                                    [(lam tl_674
                                                                    [(lam vom_mint_d_667
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_667])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_674]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_673]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_672]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_671]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_670]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_680]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_629
                                                                    [(lam lookup_fn_649
                                                                    [lookup_fn_649
                                                                    voa_outer_p_629])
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
                                                                    (lam lookup_lst_650
                                                                    [(lam lookup_empty_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_651
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_652
                                                                    [(lam lookup_key_653
                                                                    [(lam lookup_match_654
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_654
                                                                    (delay
                                                                    [(lam voa_inner_m_630
                                                                    [(lam voa_inner_p_631
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    voa_inner_p_631])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_amount_d_632
                                                                    [(builtin unIData)
                                                                    voa_amount_d_632])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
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
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_630]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_652]])
                                                                    (delay
                                                                    [(lam lookup_tail_655
                                                                    [lookup_self
                                                                    lookup_tail_655])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_650]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_653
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
                                                                    lookup_head_p_652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_650]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_650]]))]])
                                                                    [(lam pair_626
                                                                    [(lam txfields_616
                                                                    [(lam tl_617
                                                                    [(lam tl_618
                                                                    [(lam tl_619
                                                                    [(lam tl_620
                                                                    [(lam vom_mint_d_613
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_613])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_620]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_619]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_617]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_626]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_521
                                                                    [(lam sov_name_b_522
                                                                    [(lam pair_605
                                                                    [(lam txfields_599
                                                                    [(lam tl_600
                                                                    [(lam tl_601
                                                                    [(lam sov_outs_d_513
                                                                    [(lam sov_outs_l_514
                                                                    [(lam sov_walker_515
                                                                    [sov_walker_515
                                                                    sov_outs_l_514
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
                                                                    (lam sov_self_516
                                                                    (lam sov_lst_517
                                                                    (lam sov_acc_518
                                                                    [(lam sov_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_537
                                                                    (delay
                                                                    sov_acc_518)
                                                                    (delay
                                                                    [(lam sov_head_523
                                                                    [(lam pair_594
                                                                    [(lam sov_toflds_524
                                                                    [(lam sov_addr_525
                                                                    [(lam pair_590
                                                                    [(lam sov_aflds_526
                                                                    [(lam sov_cred_527
                                                                    [(lam sov_cpair_528
                                                                    [(lam sov_ctag_529
                                                                    [(lam sov_isscr_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_538
                                                                    (delay
                                                                    [(lam sov_cflds_530
                                                                    [(lam sov_ahash_531
                                                                    [(lam sov_hashe_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_539
                                                                    (delay
                                                                    [(lam tl_580
                                                                    [(lam sov_val_532
                                                                    [(lam sov_outer_533
                                                                    [(lam sov_amt_534
                                                                    [(lam sov_acc1_535
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc1_535])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_518
                                                                    sov_amt_534]])
                                                                    [(lam lookup_fn_566
                                                                    [lookup_fn_566
                                                                    sov_outer_533])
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
                                                                    (lam lookup_lst_567
                                                                    [(lam lookup_empty_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_568
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_569
                                                                    [(lam lookup_key_570
                                                                    [(lam lookup_match_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_571
                                                                    (delay
                                                                    [(lam voa_inner_m_547
                                                                    [(lam voa_inner_p_548
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    voa_inner_p_548])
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
                                                                    [(lam voa_amount_d_549
                                                                    [(builtin unIData)
                                                                    voa_amount_d_549])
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
                                                                    sov_name_b_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_547]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_569]])
                                                                    (delay
                                                                    [(lam lookup_tail_572
                                                                    [lookup_self
                                                                    lookup_tail_572])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_567]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_570
                                                                    sov_policy_b_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_569]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_567]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_567]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_532]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_524]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_531
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_528]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_529
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_528]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_527]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_524]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_517]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_517]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_605]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_451
                                                                    adatum_exp_455]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_450]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_449]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_482]])
                                                                    [(builtin unConstrData)
                                                                    txout_446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_445]])
                                                                    [(builtin unListData)
                                                                    outputs_d_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_493]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_473]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_472]])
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
                                                                    adatum_l_471]])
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
                                                                    adatum_l_470]])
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
                                                                    adatum_l_469]])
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
                                                                    adatum_l_468]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_463
                                                                    adatum_l_467]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_464
                                                                    adatum_l_466]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_465
                                                                    adatum_nil_452]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_JR_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SR_SUPPLY_uw_176]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_416
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_415]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_413]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_414
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_410]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_407]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_406]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_435]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_441]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_396
                                                                    [(lam txfields_390
                                                                    [(lam tl_391
                                                                    [(lam tl_392
                                                                    [(lam cto_outs_d_345
                                                                    [(lam cto_outs_l_346
                                                                    [(lam cto_walker_347
                                                                    [cto_walker_347
                                                                    cto_outs_l_346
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
                                                                    (lam cto_self_348
                                                                    (lam cto_lst_349
                                                                    (lam cto_acc_350
                                                                    [(lam cto_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_364
                                                                    (delay
                                                                    cto_acc_350)
                                                                    (delay
                                                                    [(lam cto_head_353
                                                                    [(lam pair_385
                                                                    [(lam cto_toflds_354
                                                                    [(lam cto_addr_355
                                                                    [(lam pair_381
                                                                    [(lam cto_aflds_356
                                                                    [(lam cto_cred_357
                                                                    [(lam cto_cpair_358
                                                                    [(lam cto_ctag_359
                                                                    [(lam cto_isscr_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_365
                                                                    (delay
                                                                    [(lam cto_cflds_360
                                                                    [(lam cto_hash_361
                                                                    [(lam cto_hashe_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_366
                                                                    (delay
                                                                    [(lam cto_acc1_362
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc1_362])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_350
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_361
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_360]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_358]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_359
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_358]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_381]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_355]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_385]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_349]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_396]])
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
                                                                    [(lam x_179_int_182
                                                                    [(lam y_180_int_183
                                                                    [(builtin addInteger)
                                                                    x_179_int_182
                                                                    y_180_int_183])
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
                                                                    [(lam x_169_int_172
                                                                    [(lam y_170_int_173
                                                                    [(builtin addInteger)
                                                                    x_169_int_172
                                                                    y_170_int_173])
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
                                                                    [(lam x_158_int_161
                                                                    [(builtin multiplyInteger)
                                                                    x_158_int_161
                                                                    WS_JUNIOR_EQUITY])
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
                                                                    [(lam x_150_int_153
                                                                    [(lam y_151_int_154
                                                                    [(builtin multiplyInteger)
                                                                    x_150_int_153
                                                                    y_151_int_154])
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
                                                                    POOL_REDEEMER]]]]]]]])]))]))]))]))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_328
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_328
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
                                                                    [(lam x_188_int_192
                                                                    [(lam gt_result_193
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_193
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_188_int_192]])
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
                                                                    [(lam x_195_int_199
                                                                    [(lam y_196_int_200
                                                                    [(builtin lessThanInteger)
                                                                    y_196_int_200
                                                                    x_195_int_199])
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
                                                                    [(lam gt_result_207
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_207
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_JUNIOR_EQUITY]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_CROSS_LHS
                                                                    [(lam WS_CROSS_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_226
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_226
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
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SR_SUPPLY_uw_235
                                                                    [(lam WS_NEW_JR_SUPPLY
                                                                    [(lam WS_EXPECTED_JR_MINT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_403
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
                                                                    [(lam pair_441
                                                                    [(lam txfields_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
                                                                    [(lam ash_outs_d_405
                                                                    [(lam ash_outs_l_406
                                                                    [(lam ash_out_407
                                                                    [(lam pair_430
                                                                    [(lam ash_out_fields_408
                                                                    [(lam ash_addr_409
                                                                    [(lam ash_addr_pair_410
                                                                    [(lam ash_addr_fields_411
                                                                    [(lam ash_pc_412
                                                                    [(lam ash_pc_pair_413
                                                                    [(lam ash_pc_tag_414
                                                                    [(lam ash_is_script_417
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_417
                                                                    (delay
                                                                    [(lam ash_pc_fields_415
                                                                    [(lam ash_hash_416
                                                                    [(lam ash_hash_eq_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_418
                                                                    (delay
                                                                    [(lam adatum_f_463
                                                                    [(lam adatum_f_464
                                                                    [(lam adatum_f_465
                                                                    [(lam adatum_nil_452
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_l_472
                                                                    [(lam adatum_l_473
                                                                    [(lam adatum_exp_455
                                                                    [(lam pair_493
                                                                    [(lam txfields_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam outputs_d_444
                                                                    [(lam outputs_l_445
                                                                    [(lam txout_446
                                                                    [(lam pair_482
                                                                    [(lam outfields_447
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam outdatum_448
                                                                    [(lam dpair_449
                                                                    [(lam dfields_450
                                                                    [(lam adatum_451
                                                                    [(lam eq_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_456
                                                                    (delay
                                                                    [(lam WS_ACTUAL_BALANCE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_612
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_BALANCE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_666
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_666
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_SR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_JR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_720
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_JR_MINT
                                                                    WS_EXPECTED_JR_MINT]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_683
                                                                    [(lam lookup_fn_703
                                                                    [lookup_fn_703
                                                                    voa_outer_p_683])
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
                                                                    (lam lookup_lst_704
                                                                    [(lam lookup_empty_705
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_705
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_706
                                                                    [(lam lookup_key_707
                                                                    [(lam lookup_match_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_708
                                                                    (delay
                                                                    [(lam voa_inner_m_684
                                                                    [(lam voa_inner_p_685
                                                                    [(lam lookup_fn_689
                                                                    [lookup_fn_689
                                                                    voa_inner_p_685])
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
                                                                    (lam lookup_lst_690
                                                                    [(lam lookup_empty_691
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_691
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_692
                                                                    [(lam lookup_key_693
                                                                    [(lam lookup_match_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_694
                                                                    (delay
                                                                    [(lam voa_amount_d_686
                                                                    [(builtin unIData)
                                                                    voa_amount_d_686])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_692]])
                                                                    (delay
                                                                    [(lam lookup_tail_695
                                                                    [lookup_self
                                                                    lookup_tail_695])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_690]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_693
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_692]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_690]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_690]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_706]])
                                                                    (delay
                                                                    [(lam lookup_tail_709
                                                                    [lookup_self
                                                                    lookup_tail_709])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_704]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_707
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
                                                                    lookup_head_p_706]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_704]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_704]]))]])
                                                                    [(lam pair_680
                                                                    [(lam txfields_670
                                                                    [(lam tl_671
                                                                    [(lam tl_672
                                                                    [(lam tl_673
                                                                    [(lam tl_674
                                                                    [(lam vom_mint_d_667
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_667])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_674]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_673]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_672]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_671]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_670]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_680]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_629
                                                                    [(lam lookup_fn_649
                                                                    [lookup_fn_649
                                                                    voa_outer_p_629])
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
                                                                    (lam lookup_lst_650
                                                                    [(lam lookup_empty_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_651
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_652
                                                                    [(lam lookup_key_653
                                                                    [(lam lookup_match_654
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_654
                                                                    (delay
                                                                    [(lam voa_inner_m_630
                                                                    [(lam voa_inner_p_631
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    voa_inner_p_631])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_amount_d_632
                                                                    [(builtin unIData)
                                                                    voa_amount_d_632])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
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
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_630]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_652]])
                                                                    (delay
                                                                    [(lam lookup_tail_655
                                                                    [lookup_self
                                                                    lookup_tail_655])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_650]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_653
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
                                                                    lookup_head_p_652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_650]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_650]]))]])
                                                                    [(lam pair_626
                                                                    [(lam txfields_616
                                                                    [(lam tl_617
                                                                    [(lam tl_618
                                                                    [(lam tl_619
                                                                    [(lam tl_620
                                                                    [(lam vom_mint_d_613
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_613])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_620]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_619]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_617]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_626]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_521
                                                                    [(lam sov_name_b_522
                                                                    [(lam pair_605
                                                                    [(lam txfields_599
                                                                    [(lam tl_600
                                                                    [(lam tl_601
                                                                    [(lam sov_outs_d_513
                                                                    [(lam sov_outs_l_514
                                                                    [(lam sov_walker_515
                                                                    [sov_walker_515
                                                                    sov_outs_l_514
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
                                                                    (lam sov_self_516
                                                                    (lam sov_lst_517
                                                                    (lam sov_acc_518
                                                                    [(lam sov_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_537
                                                                    (delay
                                                                    sov_acc_518)
                                                                    (delay
                                                                    [(lam sov_head_523
                                                                    [(lam pair_594
                                                                    [(lam sov_toflds_524
                                                                    [(lam sov_addr_525
                                                                    [(lam pair_590
                                                                    [(lam sov_aflds_526
                                                                    [(lam sov_cred_527
                                                                    [(lam sov_cpair_528
                                                                    [(lam sov_ctag_529
                                                                    [(lam sov_isscr_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_538
                                                                    (delay
                                                                    [(lam sov_cflds_530
                                                                    [(lam sov_ahash_531
                                                                    [(lam sov_hashe_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_539
                                                                    (delay
                                                                    [(lam tl_580
                                                                    [(lam sov_val_532
                                                                    [(lam sov_outer_533
                                                                    [(lam sov_amt_534
                                                                    [(lam sov_acc1_535
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc1_535])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_518
                                                                    sov_amt_534]])
                                                                    [(lam lookup_fn_566
                                                                    [lookup_fn_566
                                                                    sov_outer_533])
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
                                                                    (lam lookup_lst_567
                                                                    [(lam lookup_empty_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_568
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_569
                                                                    [(lam lookup_key_570
                                                                    [(lam lookup_match_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_571
                                                                    (delay
                                                                    [(lam voa_inner_m_547
                                                                    [(lam voa_inner_p_548
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    voa_inner_p_548])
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
                                                                    [(lam voa_amount_d_549
                                                                    [(builtin unIData)
                                                                    voa_amount_d_549])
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
                                                                    sov_name_b_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_547]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_569]])
                                                                    (delay
                                                                    [(lam lookup_tail_572
                                                                    [lookup_self
                                                                    lookup_tail_572])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_567]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_570
                                                                    sov_policy_b_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_569]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_567]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_567]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_532]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_524]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_531
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_528]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_529
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_528]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_527]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_524]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_517]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_517]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_605]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_451
                                                                    adatum_exp_455]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_450]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_449]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_482]])
                                                                    [(builtin unConstrData)
                                                                    txout_446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_445]])
                                                                    [(builtin unListData)
                                                                    outputs_d_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_493]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_473]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_472]])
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
                                                                    adatum_l_471]])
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
                                                                    adatum_l_470]])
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
                                                                    adatum_l_469]])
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
                                                                    adatum_l_468]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_463
                                                                    adatum_l_467]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_464
                                                                    adatum_l_466]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_465
                                                                    adatum_nil_452]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_JR_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SR_SUPPLY_uw_235]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_416
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_415]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_413]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_414
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_410]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_407]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_406]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_435]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_441]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_396
                                                                    [(lam txfields_390
                                                                    [(lam tl_391
                                                                    [(lam tl_392
                                                                    [(lam cto_outs_d_345
                                                                    [(lam cto_outs_l_346
                                                                    [(lam cto_walker_347
                                                                    [cto_walker_347
                                                                    cto_outs_l_346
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
                                                                    (lam cto_self_348
                                                                    (lam cto_lst_349
                                                                    (lam cto_acc_350
                                                                    [(lam cto_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_364
                                                                    (delay
                                                                    cto_acc_350)
                                                                    (delay
                                                                    [(lam cto_head_353
                                                                    [(lam pair_385
                                                                    [(lam cto_toflds_354
                                                                    [(lam cto_addr_355
                                                                    [(lam pair_381
                                                                    [(lam cto_aflds_356
                                                                    [(lam cto_cred_357
                                                                    [(lam cto_cpair_358
                                                                    [(lam cto_ctag_359
                                                                    [(lam cto_isscr_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_365
                                                                    (delay
                                                                    [(lam cto_cflds_360
                                                                    [(lam cto_hash_361
                                                                    [(lam cto_hashe_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_366
                                                                    (delay
                                                                    [(lam cto_acc1_362
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc1_362])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_350
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_361
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_360]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_358]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_359
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_358]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_381]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_355]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_385]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_349]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_396]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam y_247_int_249
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_247_int_249])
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
                                                                    [(lam x_238_int_241
                                                                    [(lam y_239_int_242
                                                                    [(builtin subtractInteger)
                                                                    x_238_int_241
                                                                    y_239_int_242])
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
                                                                    [(lam x_228_int_231
                                                                    [(lam y_229_int_232
                                                                    [(builtin subtractInteger)
                                                                    x_228_int_231
                                                                    y_229_int_232])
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
                                                                    [(lam x_217_int_220
                                                                    [(builtin multiplyInteger)
                                                                    x_217_int_220
                                                                    WS_JUNIOR_EQUITY])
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
                                                                    [(lam x_209_int_212
                                                                    [(lam y_210_int_213
                                                                    [(builtin multiplyInteger)
                                                                    x_209_int_212
                                                                    y_210_int_213])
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
                                                                    [(lam cc_unwrapped_323
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_323
                                                                    (con integer 4)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam ignore_311
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_284_int_288
                                                                    [(lam gt_result_289
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_289
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_284_int_288]])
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
                                                                    [(lam x_291_int_295
                                                                    [(lam y_292_int_296
                                                                    [(builtin lessThanInteger)
                                                                    y_292_int_296
                                                                    x_291_int_295])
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
                                                                    [(lam WS_NEW_BALANCE
                                                                    [(lam WS_NEW_SR_SUPPLY_uw_307
                                                                    [(lam WS_NEW_JR_SUPPLY_uw_309
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_403
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_403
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
                                                                    [(lam pair_441
                                                                    [(lam txfields_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
                                                                    [(lam ash_outs_d_405
                                                                    [(lam ash_outs_l_406
                                                                    [(lam ash_out_407
                                                                    [(lam pair_430
                                                                    [(lam ash_out_fields_408
                                                                    [(lam ash_addr_409
                                                                    [(lam ash_addr_pair_410
                                                                    [(lam ash_addr_fields_411
                                                                    [(lam ash_pc_412
                                                                    [(lam ash_pc_pair_413
                                                                    [(lam ash_pc_tag_414
                                                                    [(lam ash_is_script_417
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_417
                                                                    (delay
                                                                    [(lam ash_pc_fields_415
                                                                    [(lam ash_hash_416
                                                                    [(lam ash_hash_eq_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_418
                                                                    (delay
                                                                    [(lam adatum_f_463
                                                                    [(lam adatum_f_464
                                                                    [(lam adatum_f_465
                                                                    [(lam adatum_nil_452
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_l_472
                                                                    [(lam adatum_l_473
                                                                    [(lam adatum_exp_455
                                                                    [(lam pair_493
                                                                    [(lam txfields_487
                                                                    [(lam tl_488
                                                                    [(lam tl_489
                                                                    [(lam outputs_d_444
                                                                    [(lam outputs_l_445
                                                                    [(lam txout_446
                                                                    [(lam pair_482
                                                                    [(lam outfields_447
                                                                    [(lam tl_477
                                                                    [(lam tl_478
                                                                    [(lam outdatum_448
                                                                    [(lam dpair_449
                                                                    [(lam dfields_450
                                                                    [(lam adatum_451
                                                                    [(lam eq_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_456
                                                                    (delay
                                                                    [(lam WS_ACTUAL_BALANCE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_612
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_BALANCE
                                                                    WS_NEW_BALANCE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_SR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_666
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_666
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_SR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_JR_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_720
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_JR_MINT
                                                                    (con integer 0)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_683
                                                                    [(lam lookup_fn_703
                                                                    [lookup_fn_703
                                                                    voa_outer_p_683])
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
                                                                    (lam lookup_lst_704
                                                                    [(lam lookup_empty_705
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_705
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_706
                                                                    [(lam lookup_key_707
                                                                    [(lam lookup_match_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_708
                                                                    (delay
                                                                    [(lam voa_inner_m_684
                                                                    [(lam voa_inner_p_685
                                                                    [(lam lookup_fn_689
                                                                    [lookup_fn_689
                                                                    voa_inner_p_685])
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
                                                                    (lam lookup_lst_690
                                                                    [(lam lookup_empty_691
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_691
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_692
                                                                    [(lam lookup_key_693
                                                                    [(lam lookup_match_694
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_694
                                                                    (delay
                                                                    [(lam voa_amount_d_686
                                                                    [(builtin unIData)
                                                                    voa_amount_d_686])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_692]])
                                                                    (delay
                                                                    [(lam lookup_tail_695
                                                                    [lookup_self
                                                                    lookup_tail_695])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_690]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_693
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_692]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_690]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_690]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_706]])
                                                                    (delay
                                                                    [(lam lookup_tail_709
                                                                    [lookup_self
                                                                    lookup_tail_709])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_704]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_707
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
                                                                    lookup_head_p_706]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_704]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_704]]))]])
                                                                    [(lam pair_680
                                                                    [(lam txfields_670
                                                                    [(lam tl_671
                                                                    [(lam tl_672
                                                                    [(lam tl_673
                                                                    [(lam tl_674
                                                                    [(lam vom_mint_d_667
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_667])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_674]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_673]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_672]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_671]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_670]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_680]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam voa_outer_p_629
                                                                    [(lam lookup_fn_649
                                                                    [lookup_fn_649
                                                                    voa_outer_p_629])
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
                                                                    (lam lookup_lst_650
                                                                    [(lam lookup_empty_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_651
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_652
                                                                    [(lam lookup_key_653
                                                                    [(lam lookup_match_654
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_654
                                                                    (delay
                                                                    [(lam voa_inner_m_630
                                                                    [(lam voa_inner_p_631
                                                                    [(lam lookup_fn_635
                                                                    [lookup_fn_635
                                                                    voa_inner_p_631])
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
                                                                    (lam lookup_lst_636
                                                                    [(lam lookup_empty_637
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_637
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_638
                                                                    [(lam lookup_key_639
                                                                    [(lam lookup_match_640
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_640
                                                                    (delay
                                                                    [(lam voa_amount_d_632
                                                                    [(builtin unIData)
                                                                    voa_amount_d_632])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_638]])
                                                                    (delay
                                                                    [(lam lookup_tail_641
                                                                    [lookup_self
                                                                    lookup_tail_641])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_636]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_639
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
                                                                    lookup_head_p_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_636]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_636]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_630]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_652]])
                                                                    (delay
                                                                    [(lam lookup_tail_655
                                                                    [lookup_self
                                                                    lookup_tail_655])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_650]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_653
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
                                                                    lookup_head_p_652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_650]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_650]]))]])
                                                                    [(lam pair_626
                                                                    [(lam txfields_616
                                                                    [(lam tl_617
                                                                    [(lam tl_618
                                                                    [(lam tl_619
                                                                    [(lam tl_620
                                                                    [(lam vom_mint_d_613
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_613])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_620]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_619]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_618]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_617]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_616]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_626]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam sov_policy_b_521
                                                                    [(lam sov_name_b_522
                                                                    [(lam pair_605
                                                                    [(lam txfields_599
                                                                    [(lam tl_600
                                                                    [(lam tl_601
                                                                    [(lam sov_outs_d_513
                                                                    [(lam sov_outs_l_514
                                                                    [(lam sov_walker_515
                                                                    [sov_walker_515
                                                                    sov_outs_l_514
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
                                                                    (lam sov_self_516
                                                                    (lam sov_lst_517
                                                                    (lam sov_acc_518
                                                                    [(lam sov_empty_537
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_537
                                                                    (delay
                                                                    sov_acc_518)
                                                                    (delay
                                                                    [(lam sov_head_523
                                                                    [(lam pair_594
                                                                    [(lam sov_toflds_524
                                                                    [(lam sov_addr_525
                                                                    [(lam pair_590
                                                                    [(lam sov_aflds_526
                                                                    [(lam sov_cred_527
                                                                    [(lam sov_cpair_528
                                                                    [(lam sov_ctag_529
                                                                    [(lam sov_isscr_538
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_538
                                                                    (delay
                                                                    [(lam sov_cflds_530
                                                                    [(lam sov_ahash_531
                                                                    [(lam sov_hashe_539
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_539
                                                                    (delay
                                                                    [(lam tl_580
                                                                    [(lam sov_val_532
                                                                    [(lam sov_outer_533
                                                                    [(lam sov_amt_534
                                                                    [(lam sov_acc1_535
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc1_535])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_518
                                                                    sov_amt_534]])
                                                                    [(lam lookup_fn_566
                                                                    [lookup_fn_566
                                                                    sov_outer_533])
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
                                                                    (lam lookup_lst_567
                                                                    [(lam lookup_empty_568
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_568
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_569
                                                                    [(lam lookup_key_570
                                                                    [(lam lookup_match_571
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_571
                                                                    (delay
                                                                    [(lam voa_inner_m_547
                                                                    [(lam voa_inner_p_548
                                                                    [(lam lookup_fn_552
                                                                    [lookup_fn_552
                                                                    voa_inner_p_548])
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
                                                                    [(lam voa_amount_d_549
                                                                    [(builtin unIData)
                                                                    voa_amount_d_549])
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
                                                                    sov_name_b_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_555]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_553]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_553]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_547]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_569]])
                                                                    (delay
                                                                    [(lam lookup_tail_572
                                                                    [lookup_self
                                                                    lookup_tail_572])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_567]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_570
                                                                    sov_policy_b_521]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_569]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_567]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_567]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_532]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_524]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_531
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_530]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_528]])
                                                                    (delay
                                                                    [(lam sov_tail_536
                                                                    [sov_self_516
                                                                    sov_tail_536
                                                                    sov_acc_518])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_517]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_529
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_528]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_527]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_525]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_524]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_594]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_517]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_517]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_513]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_601]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_600]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_599]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_605]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_451
                                                                    adatum_exp_455]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_450]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_449]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_448]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_478]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_477]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_482]])
                                                                    [(builtin unConstrData)
                                                                    txout_446]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_445]])
                                                                    [(builtin unListData)
                                                                    outputs_d_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_489]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_488]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_493]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_473]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_472]])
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
                                                                    adatum_l_471]])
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
                                                                    adatum_l_470]])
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
                                                                    adatum_l_469]])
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
                                                                    adatum_l_468]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_463
                                                                    adatum_l_467]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_464
                                                                    adatum_l_466]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_465
                                                                    adatum_nil_452]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_JR_SUPPLY_uw_309]])
                                                                    [(builtin iData)
                                                                    WS_NEW_SR_SUPPLY_uw_307]])
                                                                    [(builtin iData)
                                                                    WS_NEW_BALANCE]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_416
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_415]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_413]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_414
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_413]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_412]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_411]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_410]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_409]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_408]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_430]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_407]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_406]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_405]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_435]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_441]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_396
                                                                    [(lam txfields_390
                                                                    [(lam tl_391
                                                                    [(lam tl_392
                                                                    [(lam cto_outs_d_345
                                                                    [(lam cto_outs_l_346
                                                                    [(lam cto_walker_347
                                                                    [cto_walker_347
                                                                    cto_outs_l_346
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
                                                                    (lam cto_self_348
                                                                    (lam cto_lst_349
                                                                    (lam cto_acc_350
                                                                    [(lam cto_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_364
                                                                    (delay
                                                                    cto_acc_350)
                                                                    (delay
                                                                    [(lam cto_head_353
                                                                    [(lam pair_385
                                                                    [(lam cto_toflds_354
                                                                    [(lam cto_addr_355
                                                                    [(lam pair_381
                                                                    [(lam cto_aflds_356
                                                                    [(lam cto_cred_357
                                                                    [(lam cto_cpair_358
                                                                    [(lam cto_ctag_359
                                                                    [(lam cto_isscr_365
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_365
                                                                    (delay
                                                                    [(lam cto_cflds_360
                                                                    [(lam cto_hash_361
                                                                    [(lam cto_hashe_366
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_366
                                                                    (delay
                                                                    [(lam cto_acc1_362
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc1_362])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_350
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_361
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_360]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_358]])
                                                                    (delay
                                                                    [(lam cto_tail_363
                                                                    [cto_self_348
                                                                    cto_tail_363
                                                                    cto_acc_350])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_349]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_359
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_358]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_357]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_356]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_381]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_355]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_385]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_353]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_349]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_392]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_391]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_390]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_396]])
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
                                                                    [(lam x_300_int_303
                                                                    [(lam y_301_int_304
                                                                    [(builtin subtractInteger)
                                                                    x_300_int_303
                                                                    y_301_int_304])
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
                                                                    POOL_DATUM]]]]]]]]]]])]))]))
                                                                    [(lam pair_281
                                                                    [(lam txfields_263
                                                                    [(lam tl_264
                                                                    [(lam tl_265
                                                                    [(lam tl_266
                                                                    [(lam tl_267
                                                                    [(lam tl_268
                                                                    [(lam tl_269
                                                                    [(lam tl_270
                                                                    [(lam tl_271
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_253
                                                                    [check_sig_253
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]])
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
                                                                    (lam sigs_251
                                                                    (lam pkh_252
                                                                    [(lam empty_255
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_255
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_257
                                                                    [(lam match_259
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_259
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_261
                                                                    [self
                                                                    rest_261
                                                                    pkh_252])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_251]])]))
                                                                    [(builtin equalsData)
                                                                    sig_257
                                                                    pkh_252]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_251]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_251]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_271]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_270]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_269]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_268]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_267]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_266]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_265]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_264]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_263]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_281]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))]))]))]))]))
                                                 [(lam x_313_int_316
                                                    [(lam y_314_int_317
                                                       [(builtin subtractInteger)
                                                         x_313_int_316
                                                         y_314_int_317])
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
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe77777777)]])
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