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
                                               [(lam WS_FEE_COMP
                                                  (force
                                                    [(force
                                                       (builtin ifThenElse))
                                                      [(lam cc_unwrapped_337
                                                         [(builtin equalsInteger)
                                                           cc_unwrapped_337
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
                                                              [(lam WS_NUM
                                                                 [(lam WS_DEN
                                                                    [(lam WS_DY
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_41_int_44
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY
                                                                    y_41_int_44])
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
                                                                    POOL_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_RESERVE_A
                                                                    [(lam WS_NEW_RESERVE_B
                                                                    [(lam WS_NEW_LP_SUPPLY_uw_60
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
                                                                    [(lam WS_POOL_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_397
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_POOL_OUT_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_435
                                                                    [(lam txfields_429
                                                                    [(lam tl_430
                                                                    [(lam tl_431
                                                                    [(lam ash_outs_d_399
                                                                    [(lam ash_outs_l_400
                                                                    [(lam ash_out_401
                                                                    [(lam pair_424
                                                                    [(lam ash_out_fields_402
                                                                    [(lam ash_addr_403
                                                                    [(lam ash_addr_pair_404
                                                                    [(lam ash_addr_fields_405
                                                                    [(lam ash_pc_406
                                                                    [(lam ash_pc_pair_407
                                                                    [(lam ash_pc_tag_408
                                                                    [(lam ash_is_script_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_411
                                                                    (delay
                                                                    [(lam ash_pc_fields_409
                                                                    [(lam ash_hash_410
                                                                    [(lam ash_hash_eq_412
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_412
                                                                    (delay
                                                                    [(lam adatum_f_458
                                                                    [(lam adatum_f_459
                                                                    [(lam adatum_f_460
                                                                    [(lam adatum_nil_446
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_l_465
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_exp_449
                                                                    [(lam pair_491
                                                                    [(lam txfields_485
                                                                    [(lam tl_486
                                                                    [(lam tl_487
                                                                    [(lam outputs_d_438
                                                                    [(lam outputs_l_439
                                                                    [(lam txout_440
                                                                    [(lam pair_480
                                                                    [(lam outfields_441
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outdatum_442
                                                                    [(lam dpair_443
                                                                    [(lam dfields_444
                                                                    [(lam adatum_445
                                                                    [(lam eq_450
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_450
                                                                    (delay
                                                                    [(lam WS_ACTUAL_A
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_608
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_608
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_A
                                                                    WS_NEW_RESERVE_A]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_B
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_708
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_B
                                                                    WS_NEW_RESERVE_B]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_762
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_762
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
                                                                    [(lam voa_outer_p_725
                                                                    [(lam lookup_fn_745
                                                                    [lookup_fn_745
                                                                    voa_outer_p_725])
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
                                                                    (lam lookup_lst_746
                                                                    [(lam lookup_empty_747
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_747
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_748
                                                                    [(lam lookup_key_749
                                                                    [(lam lookup_match_750
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_750
                                                                    (delay
                                                                    [(lam voa_inner_m_726
                                                                    [(lam voa_inner_p_727
                                                                    [(lam lookup_fn_731
                                                                    [lookup_fn_731
                                                                    voa_inner_p_727])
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
                                                                    (lam lookup_lst_732
                                                                    [(lam lookup_empty_733
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_733
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_734
                                                                    [(lam lookup_key_735
                                                                    [(lam lookup_match_736
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_736
                                                                    (delay
                                                                    [(lam voa_amount_d_728
                                                                    [(builtin unIData)
                                                                    voa_amount_d_728])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_734]])
                                                                    (delay
                                                                    [(lam lookup_tail_737
                                                                    [lookup_self
                                                                    lookup_tail_737])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_732]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_735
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_734]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_732]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_732]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_726]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_748]])
                                                                    (delay
                                                                    [(lam lookup_tail_751
                                                                    [lookup_self
                                                                    lookup_tail_751])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_746]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_749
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
                                                                    lookup_head_p_748]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_746]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_746]]))]])
                                                                    [(lam pair_722
                                                                    [(lam txfields_712
                                                                    [(lam tl_713
                                                                    [(lam tl_714
                                                                    [(lam tl_715
                                                                    [(lam tl_716
                                                                    [(lam vom_mint_d_709
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_709])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_716]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_715]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_714]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_713]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_712]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_722]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam pair_701
                                                                    [(lam txfields_695
                                                                    [(lam tl_696
                                                                    [(lam tl_697
                                                                    [(lam sov_outs_d_609
                                                                    [(lam sov_outs_l_610
                                                                    [(lam sov_walker_611
                                                                    [sov_walker_611
                                                                    sov_outs_l_610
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
                                                                    (lam sov_self_612
                                                                    (lam sov_lst_613
                                                                    (lam sov_acc_614
                                                                    [(lam sov_empty_633
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_633
                                                                    (delay
                                                                    sov_acc_614)
                                                                    (delay
                                                                    [(lam sov_head_619
                                                                    [(lam pair_690
                                                                    [(lam sov_toflds_620
                                                                    [(lam sov_addr_621
                                                                    [(lam pair_686
                                                                    [(lam sov_aflds_622
                                                                    [(lam sov_cred_623
                                                                    [(lam sov_cpair_624
                                                                    [(lam sov_ctag_625
                                                                    [(lam sov_isscr_634
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_634
                                                                    (delay
                                                                    [(lam sov_cflds_626
                                                                    [(lam sov_ahash_627
                                                                    [(lam sov_hashe_635
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_635
                                                                    (delay
                                                                    [(lam tl_676
                                                                    [(lam sov_val_628
                                                                    [(lam sov_outer_629
                                                                    [(lam sov_amt_630
                                                                    [(lam sov_acc1_631
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc1_631])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_614
                                                                    sov_amt_630]])
                                                                    [(lam lookup_fn_662
                                                                    [lookup_fn_662
                                                                    sov_outer_629])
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
                                                                    (lam lookup_lst_663
                                                                    [(lam lookup_empty_664
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_664
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_665
                                                                    [(lam lookup_key_666
                                                                    [(lam lookup_match_667
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_667
                                                                    (delay
                                                                    [(lam voa_inner_m_643
                                                                    [(lam voa_inner_p_644
                                                                    [(lam lookup_fn_648
                                                                    [lookup_fn_648
                                                                    voa_inner_p_644])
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
                                                                    (lam lookup_lst_649
                                                                    [(lam lookup_empty_650
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_650
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_651
                                                                    [(lam lookup_key_652
                                                                    [(lam lookup_match_653
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_653
                                                                    (delay
                                                                    [(lam voa_amount_d_645
                                                                    [(builtin unIData)
                                                                    voa_amount_d_645])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_651]])
                                                                    (delay
                                                                    [(lam lookup_tail_654
                                                                    [lookup_self
                                                                    lookup_tail_654])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_649]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_652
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
                                                                    lookup_head_p_651]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_649]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_649]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_643]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_665]])
                                                                    (delay
                                                                    [(lam lookup_tail_668
                                                                    [lookup_self
                                                                    lookup_tail_668])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_663]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_666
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
                                                                    lookup_head_p_665]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_663]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_663]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_628]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_676]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_620]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_627
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_626]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_624]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_625
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_624]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_623]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_622]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_686]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_621]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_620]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_690]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_619]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_613]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_613]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_609]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_697]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_696]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_695]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_701]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(lam pair_601
                                                                    [(lam txfields_595
                                                                    [(lam tl_596
                                                                    [(lam tl_597
                                                                    [(lam sov_outs_d_509
                                                                    [(lam sov_outs_l_510
                                                                    [(lam sov_walker_511
                                                                    [sov_walker_511
                                                                    sov_outs_l_510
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
                                                                    (lam sov_self_512
                                                                    (lam sov_lst_513
                                                                    (lam sov_acc_514
                                                                    [(lam sov_empty_533
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_533
                                                                    (delay
                                                                    sov_acc_514)
                                                                    (delay
                                                                    [(lam sov_head_519
                                                                    [(lam pair_590
                                                                    [(lam sov_toflds_520
                                                                    [(lam sov_addr_521
                                                                    [(lam pair_586
                                                                    [(lam sov_aflds_522
                                                                    [(lam sov_cred_523
                                                                    [(lam sov_cpair_524
                                                                    [(lam sov_ctag_525
                                                                    [(lam sov_isscr_534
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_534
                                                                    (delay
                                                                    [(lam sov_cflds_526
                                                                    [(lam sov_ahash_527
                                                                    [(lam sov_hashe_535
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_535
                                                                    (delay
                                                                    [(lam tl_576
                                                                    [(lam sov_val_528
                                                                    [(lam sov_outer_529
                                                                    [(lam sov_amt_530
                                                                    [(lam sov_acc1_531
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc1_531])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_514
                                                                    sov_amt_530]])
                                                                    [(lam lookup_fn_562
                                                                    [lookup_fn_562
                                                                    sov_outer_529])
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
                                                                    (lam lookup_lst_563
                                                                    [(lam lookup_empty_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_564
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_565
                                                                    [(lam lookup_key_566
                                                                    [(lam lookup_match_567
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_567
                                                                    (delay
                                                                    [(lam voa_inner_m_543
                                                                    [(lam voa_inner_p_544
                                                                    [(lam lookup_fn_548
                                                                    [lookup_fn_548
                                                                    voa_inner_p_544])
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
                                                                    (lam lookup_lst_549
                                                                    [(lam lookup_empty_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_550
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_551
                                                                    [(lam lookup_key_552
                                                                    [(lam lookup_match_553
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_553
                                                                    (delay
                                                                    [(lam voa_amount_d_545
                                                                    [(builtin unIData)
                                                                    voa_amount_d_545])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_551]])
                                                                    (delay
                                                                    [(lam lookup_tail_554
                                                                    [lookup_self
                                                                    lookup_tail_554])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_549]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_552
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
                                                                    lookup_head_p_551]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_549]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_549]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_543]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_565]])
                                                                    (delay
                                                                    [(lam lookup_tail_568
                                                                    [lookup_self
                                                                    lookup_tail_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_563]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_566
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
                                                                    lookup_head_p_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_563]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_563]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_528]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_576]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_520]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_527
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_524]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_525
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_524]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_586]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_520]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_519]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_513]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_513]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_509]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_597]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_596]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_595]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_601]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_445
                                                                    adatum_exp_449]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_443]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_442]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_441]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    txout_440]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_439]])
                                                                    [(builtin unListData)
                                                                    outputs_d_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_487]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_486]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_485]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_491]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_471]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_470]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_468]])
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
                                                                    adatum_l_467]])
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
                                                                    adatum_l_466]])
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
                                                                    POOL_DATUM]]]]]]]]
                                                                    adatum_l_465]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_458
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_459
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_460
                                                                    adatum_l_462]])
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
                                                                    adatum_nil_446]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_LP_SUPPLY_uw_60]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_B]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_A]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_410
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_409]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_407]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_408
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_407]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_406]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_405]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_404]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_403]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_402]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_401]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_400]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_399]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_431]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_429]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_435]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_390
                                                                    [(lam txfields_384
                                                                    [(lam tl_385
                                                                    [(lam tl_386
                                                                    [(lam cto_outs_d_339
                                                                    [(lam cto_outs_l_340
                                                                    [(lam cto_walker_341
                                                                    [cto_walker_341
                                                                    cto_outs_l_340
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
                                                                    (lam cto_self_342
                                                                    (lam cto_lst_343
                                                                    (lam cto_acc_344
                                                                    [(lam cto_empty_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_358
                                                                    (delay
                                                                    cto_acc_344)
                                                                    (delay
                                                                    [(lam cto_head_347
                                                                    [(lam pair_379
                                                                    [(lam cto_toflds_348
                                                                    [(lam cto_addr_349
                                                                    [(lam pair_375
                                                                    [(lam cto_aflds_350
                                                                    [(lam cto_cred_351
                                                                    [(lam cto_cpair_352
                                                                    [(lam cto_ctag_353
                                                                    [(lam cto_isscr_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_359
                                                                    (delay
                                                                    [(lam cto_cflds_354
                                                                    [(lam cto_hash_355
                                                                    [(lam cto_hashe_360
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_360
                                                                    (delay
                                                                    [(lam cto_acc1_356
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc1_356])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_344
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_355
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_352]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_353
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_352]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_375]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_347]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_386]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_384]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_390]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_RESERVE_A
                                                                    WS_NEW_RESERVE_B]])
                                                                    [(lam x_63_int_66
                                                                    [(lam y_64_int_67
                                                                    [(builtin multiplyInteger)
                                                                    x_63_int_66
                                                                    y_64_int_67])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_55_int_58
                                                                    [(builtin subtractInteger)
                                                                    x_55_int_58
                                                                    WS_DY])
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
                                                                    [(lam x_47_int_50
                                                                    [(lam y_48_int_51
                                                                    [(builtin addInteger)
                                                                    x_47_int_50
                                                                    y_48_int_51])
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
                                                                    POOL_DATUM]]]]]]]]]]]])]))
                                                                    [(builtin divideInteger)
                                                                    WS_NUM
                                                                    WS_DEN]])
                                                                   [(lam x_21
                                                                    [(lam y_22
                                                                    [(builtin addInteger)
                                                                    x_21
                                                                    y_22])
                                                                    [(lam x_25_int_28
                                                                    [(builtin multiplyInteger)
                                                                    x_25_int_28
                                                                    WS_FEE_COMP])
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
                                                                    [(builtin multiplyInteger)
                                                                    x_31_int_34
                                                                    (con integer 10000)])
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
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                [(lam x_9
                                                                   [(builtin multiplyInteger)
                                                                    x_9
                                                                    WS_FEE_COMP])
                                                                  [(lam x_13_int_16
                                                                    [(lam y_14_int_17
                                                                    [(builtin multiplyInteger)
                                                                    x_13_int_16
                                                                    y_14_int_17])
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
                                                                    POOL_DATUM]]]]]]]]]]]]]])]))
                                                      (delay
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(lam cc_unwrapped_332
                                                               [(builtin equalsInteger)
                                                                 cc_unwrapped_332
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
                                                                  [(lam x_78_int_82
                                                                    [(lam gt_result_83
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_83
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_78_int_82]])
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
                                                                    [(lam WS_NUM
                                                                    [(lam WS_DEN
                                                                    [(lam WS_DY
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_118_int_121
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY
                                                                    y_118_int_121])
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
                                                                    [(lam WS_NEW_RESERVE_A
                                                                    [(lam WS_NEW_RESERVE_B
                                                                    [(lam WS_NEW_LP_SUPPLY_uw_137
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
                                                                    [(lam WS_POOL_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_397
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_POOL_OUT_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_435
                                                                    [(lam txfields_429
                                                                    [(lam tl_430
                                                                    [(lam tl_431
                                                                    [(lam ash_outs_d_399
                                                                    [(lam ash_outs_l_400
                                                                    [(lam ash_out_401
                                                                    [(lam pair_424
                                                                    [(lam ash_out_fields_402
                                                                    [(lam ash_addr_403
                                                                    [(lam ash_addr_pair_404
                                                                    [(lam ash_addr_fields_405
                                                                    [(lam ash_pc_406
                                                                    [(lam ash_pc_pair_407
                                                                    [(lam ash_pc_tag_408
                                                                    [(lam ash_is_script_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_411
                                                                    (delay
                                                                    [(lam ash_pc_fields_409
                                                                    [(lam ash_hash_410
                                                                    [(lam ash_hash_eq_412
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_412
                                                                    (delay
                                                                    [(lam adatum_f_458
                                                                    [(lam adatum_f_459
                                                                    [(lam adatum_f_460
                                                                    [(lam adatum_nil_446
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_l_465
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_exp_449
                                                                    [(lam pair_491
                                                                    [(lam txfields_485
                                                                    [(lam tl_486
                                                                    [(lam tl_487
                                                                    [(lam outputs_d_438
                                                                    [(lam outputs_l_439
                                                                    [(lam txout_440
                                                                    [(lam pair_480
                                                                    [(lam outfields_441
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outdatum_442
                                                                    [(lam dpair_443
                                                                    [(lam dfields_444
                                                                    [(lam adatum_445
                                                                    [(lam eq_450
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_450
                                                                    (delay
                                                                    [(lam WS_ACTUAL_A
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_608
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_608
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_A
                                                                    WS_NEW_RESERVE_A]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_B
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_708
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_B
                                                                    WS_NEW_RESERVE_B]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_762
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_762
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
                                                                    [(lam voa_outer_p_725
                                                                    [(lam lookup_fn_745
                                                                    [lookup_fn_745
                                                                    voa_outer_p_725])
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
                                                                    (lam lookup_lst_746
                                                                    [(lam lookup_empty_747
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_747
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_748
                                                                    [(lam lookup_key_749
                                                                    [(lam lookup_match_750
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_750
                                                                    (delay
                                                                    [(lam voa_inner_m_726
                                                                    [(lam voa_inner_p_727
                                                                    [(lam lookup_fn_731
                                                                    [lookup_fn_731
                                                                    voa_inner_p_727])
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
                                                                    (lam lookup_lst_732
                                                                    [(lam lookup_empty_733
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_733
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_734
                                                                    [(lam lookup_key_735
                                                                    [(lam lookup_match_736
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_736
                                                                    (delay
                                                                    [(lam voa_amount_d_728
                                                                    [(builtin unIData)
                                                                    voa_amount_d_728])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_734]])
                                                                    (delay
                                                                    [(lam lookup_tail_737
                                                                    [lookup_self
                                                                    lookup_tail_737])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_732]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_735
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_734]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_732]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_732]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_726]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_748]])
                                                                    (delay
                                                                    [(lam lookup_tail_751
                                                                    [lookup_self
                                                                    lookup_tail_751])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_746]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_749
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
                                                                    lookup_head_p_748]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_746]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_746]]))]])
                                                                    [(lam pair_722
                                                                    [(lam txfields_712
                                                                    [(lam tl_713
                                                                    [(lam tl_714
                                                                    [(lam tl_715
                                                                    [(lam tl_716
                                                                    [(lam vom_mint_d_709
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_709])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_716]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_715]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_714]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_713]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_712]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_722]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam pair_701
                                                                    [(lam txfields_695
                                                                    [(lam tl_696
                                                                    [(lam tl_697
                                                                    [(lam sov_outs_d_609
                                                                    [(lam sov_outs_l_610
                                                                    [(lam sov_walker_611
                                                                    [sov_walker_611
                                                                    sov_outs_l_610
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
                                                                    (lam sov_self_612
                                                                    (lam sov_lst_613
                                                                    (lam sov_acc_614
                                                                    [(lam sov_empty_633
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_633
                                                                    (delay
                                                                    sov_acc_614)
                                                                    (delay
                                                                    [(lam sov_head_619
                                                                    [(lam pair_690
                                                                    [(lam sov_toflds_620
                                                                    [(lam sov_addr_621
                                                                    [(lam pair_686
                                                                    [(lam sov_aflds_622
                                                                    [(lam sov_cred_623
                                                                    [(lam sov_cpair_624
                                                                    [(lam sov_ctag_625
                                                                    [(lam sov_isscr_634
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_634
                                                                    (delay
                                                                    [(lam sov_cflds_626
                                                                    [(lam sov_ahash_627
                                                                    [(lam sov_hashe_635
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_635
                                                                    (delay
                                                                    [(lam tl_676
                                                                    [(lam sov_val_628
                                                                    [(lam sov_outer_629
                                                                    [(lam sov_amt_630
                                                                    [(lam sov_acc1_631
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc1_631])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_614
                                                                    sov_amt_630]])
                                                                    [(lam lookup_fn_662
                                                                    [lookup_fn_662
                                                                    sov_outer_629])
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
                                                                    (lam lookup_lst_663
                                                                    [(lam lookup_empty_664
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_664
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_665
                                                                    [(lam lookup_key_666
                                                                    [(lam lookup_match_667
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_667
                                                                    (delay
                                                                    [(lam voa_inner_m_643
                                                                    [(lam voa_inner_p_644
                                                                    [(lam lookup_fn_648
                                                                    [lookup_fn_648
                                                                    voa_inner_p_644])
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
                                                                    (lam lookup_lst_649
                                                                    [(lam lookup_empty_650
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_650
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_651
                                                                    [(lam lookup_key_652
                                                                    [(lam lookup_match_653
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_653
                                                                    (delay
                                                                    [(lam voa_amount_d_645
                                                                    [(builtin unIData)
                                                                    voa_amount_d_645])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_651]])
                                                                    (delay
                                                                    [(lam lookup_tail_654
                                                                    [lookup_self
                                                                    lookup_tail_654])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_649]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_652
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
                                                                    lookup_head_p_651]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_649]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_649]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_643]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_665]])
                                                                    (delay
                                                                    [(lam lookup_tail_668
                                                                    [lookup_self
                                                                    lookup_tail_668])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_663]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_666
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
                                                                    lookup_head_p_665]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_663]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_663]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_628]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_676]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_620]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_627
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_626]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_624]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_625
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_624]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_623]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_622]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_686]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_621]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_620]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_690]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_619]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_613]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_613]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_609]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_697]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_696]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_695]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_701]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(lam pair_601
                                                                    [(lam txfields_595
                                                                    [(lam tl_596
                                                                    [(lam tl_597
                                                                    [(lam sov_outs_d_509
                                                                    [(lam sov_outs_l_510
                                                                    [(lam sov_walker_511
                                                                    [sov_walker_511
                                                                    sov_outs_l_510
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
                                                                    (lam sov_self_512
                                                                    (lam sov_lst_513
                                                                    (lam sov_acc_514
                                                                    [(lam sov_empty_533
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_533
                                                                    (delay
                                                                    sov_acc_514)
                                                                    (delay
                                                                    [(lam sov_head_519
                                                                    [(lam pair_590
                                                                    [(lam sov_toflds_520
                                                                    [(lam sov_addr_521
                                                                    [(lam pair_586
                                                                    [(lam sov_aflds_522
                                                                    [(lam sov_cred_523
                                                                    [(lam sov_cpair_524
                                                                    [(lam sov_ctag_525
                                                                    [(lam sov_isscr_534
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_534
                                                                    (delay
                                                                    [(lam sov_cflds_526
                                                                    [(lam sov_ahash_527
                                                                    [(lam sov_hashe_535
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_535
                                                                    (delay
                                                                    [(lam tl_576
                                                                    [(lam sov_val_528
                                                                    [(lam sov_outer_529
                                                                    [(lam sov_amt_530
                                                                    [(lam sov_acc1_531
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc1_531])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_514
                                                                    sov_amt_530]])
                                                                    [(lam lookup_fn_562
                                                                    [lookup_fn_562
                                                                    sov_outer_529])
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
                                                                    (lam lookup_lst_563
                                                                    [(lam lookup_empty_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_564
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_565
                                                                    [(lam lookup_key_566
                                                                    [(lam lookup_match_567
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_567
                                                                    (delay
                                                                    [(lam voa_inner_m_543
                                                                    [(lam voa_inner_p_544
                                                                    [(lam lookup_fn_548
                                                                    [lookup_fn_548
                                                                    voa_inner_p_544])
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
                                                                    (lam lookup_lst_549
                                                                    [(lam lookup_empty_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_550
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_551
                                                                    [(lam lookup_key_552
                                                                    [(lam lookup_match_553
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_553
                                                                    (delay
                                                                    [(lam voa_amount_d_545
                                                                    [(builtin unIData)
                                                                    voa_amount_d_545])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_551]])
                                                                    (delay
                                                                    [(lam lookup_tail_554
                                                                    [lookup_self
                                                                    lookup_tail_554])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_549]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_552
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
                                                                    lookup_head_p_551]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_549]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_549]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_543]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_565]])
                                                                    (delay
                                                                    [(lam lookup_tail_568
                                                                    [lookup_self
                                                                    lookup_tail_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_563]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_566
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
                                                                    lookup_head_p_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_563]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_563]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_528]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_576]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_520]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_527
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_524]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_525
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_524]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_586]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_520]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_519]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_513]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_513]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_509]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_597]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_596]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_595]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_601]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_445
                                                                    adatum_exp_449]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_443]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_442]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_441]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    txout_440]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_439]])
                                                                    [(builtin unListData)
                                                                    outputs_d_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_487]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_486]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_485]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_491]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_471]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_470]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_468]])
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
                                                                    adatum_l_467]])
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
                                                                    adatum_l_466]])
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
                                                                    POOL_DATUM]]]]]]]]
                                                                    adatum_l_465]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_458
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_459
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_460
                                                                    adatum_l_462]])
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
                                                                    adatum_nil_446]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_LP_SUPPLY_uw_137]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_B]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_A]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_410
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_409]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_407]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_408
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_407]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_406]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_405]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_404]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_403]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_402]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_401]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_400]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_399]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_431]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_429]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_435]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_390
                                                                    [(lam txfields_384
                                                                    [(lam tl_385
                                                                    [(lam tl_386
                                                                    [(lam cto_outs_d_339
                                                                    [(lam cto_outs_l_340
                                                                    [(lam cto_walker_341
                                                                    [cto_walker_341
                                                                    cto_outs_l_340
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
                                                                    (lam cto_self_342
                                                                    (lam cto_lst_343
                                                                    (lam cto_acc_344
                                                                    [(lam cto_empty_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_358
                                                                    (delay
                                                                    cto_acc_344)
                                                                    (delay
                                                                    [(lam cto_head_347
                                                                    [(lam pair_379
                                                                    [(lam cto_toflds_348
                                                                    [(lam cto_addr_349
                                                                    [(lam pair_375
                                                                    [(lam cto_aflds_350
                                                                    [(lam cto_cred_351
                                                                    [(lam cto_cpair_352
                                                                    [(lam cto_ctag_353
                                                                    [(lam cto_isscr_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_359
                                                                    (delay
                                                                    [(lam cto_cflds_354
                                                                    [(lam cto_hash_355
                                                                    [(lam cto_hashe_360
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_360
                                                                    (delay
                                                                    [(lam cto_acc1_356
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc1_356])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_344
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_355
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_352]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_353
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_352]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_375]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_347]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_386]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_384]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_390]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_RESERVE_A
                                                                    WS_NEW_RESERVE_B]])
                                                                    [(lam x_140_int_143
                                                                    [(lam y_141_int_144
                                                                    [(builtin multiplyInteger)
                                                                    x_140_int_143
                                                                    y_141_int_144])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_130_int_133
                                                                    [(lam y_131_int_134
                                                                    [(builtin addInteger)
                                                                    x_130_int_133
                                                                    y_131_int_134])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_124_int_127
                                                                    [(builtin subtractInteger)
                                                                    x_124_int_127
                                                                    WS_DY])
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
                                                                    POOL_DATUM]]]]]]]]]]]])]))
                                                                    [(builtin divideInteger)
                                                                    WS_NUM
                                                                    WS_DEN]])
                                                                    [(lam x_98
                                                                    [(lam y_99
                                                                    [(builtin addInteger)
                                                                    x_98
                                                                    y_99])
                                                                    [(lam x_102_int_105
                                                                    [(builtin multiplyInteger)
                                                                    x_102_int_105
                                                                    WS_FEE_COMP])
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
                                                                    [(lam x_108_int_111
                                                                    [(builtin multiplyInteger)
                                                                    x_108_int_111
                                                                    (con integer 10000)])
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
                                                                    POOL_DATUM]]]]]]]]]]]]]])
                                                                    [(lam x_86
                                                                    [(builtin multiplyInteger)
                                                                    x_86
                                                                    WS_FEE_COMP])
                                                                    [(lam x_90_int_93
                                                                    [(lam y_91_int_94
                                                                    [(builtin multiplyInteger)
                                                                    x_90_int_93
                                                                    y_91_int_94])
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
                                                                    POOL_DATUM]]]]]]]]]]]]])]))
                                                            (delay
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  [(lam cc_unwrapped_327
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_327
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
                                                                    (delay
                                                                    (error))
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
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_CROSS_AB
                                                                    [(lam WS_CROSS_BA
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_189
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_189
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_CROSS_AB
                                                                    WS_CROSS_BA]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LP_DELTA
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_205_int_208
                                                                    [(builtin lessThanInteger)
                                                                    WS_LP_DELTA
                                                                    y_205_int_208])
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
                                                                    POOL_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_RESERVE_A
                                                                    [(lam WS_NEW_RESERVE_B
                                                                    [(lam WS_NEW_LP_SUPPLY
                                                                    [(lam WS_POOL_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_397
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_POOL_OUT_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_435
                                                                    [(lam txfields_429
                                                                    [(lam tl_430
                                                                    [(lam tl_431
                                                                    [(lam ash_outs_d_399
                                                                    [(lam ash_outs_l_400
                                                                    [(lam ash_out_401
                                                                    [(lam pair_424
                                                                    [(lam ash_out_fields_402
                                                                    [(lam ash_addr_403
                                                                    [(lam ash_addr_pair_404
                                                                    [(lam ash_addr_fields_405
                                                                    [(lam ash_pc_406
                                                                    [(lam ash_pc_pair_407
                                                                    [(lam ash_pc_tag_408
                                                                    [(lam ash_is_script_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_411
                                                                    (delay
                                                                    [(lam ash_pc_fields_409
                                                                    [(lam ash_hash_410
                                                                    [(lam ash_hash_eq_412
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_412
                                                                    (delay
                                                                    [(lam adatum_f_458
                                                                    [(lam adatum_f_459
                                                                    [(lam adatum_f_460
                                                                    [(lam adatum_nil_446
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_l_465
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_exp_449
                                                                    [(lam pair_491
                                                                    [(lam txfields_485
                                                                    [(lam tl_486
                                                                    [(lam tl_487
                                                                    [(lam outputs_d_438
                                                                    [(lam outputs_l_439
                                                                    [(lam txout_440
                                                                    [(lam pair_480
                                                                    [(lam outfields_441
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outdatum_442
                                                                    [(lam dpair_443
                                                                    [(lam dfields_444
                                                                    [(lam adatum_445
                                                                    [(lam eq_450
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_450
                                                                    (delay
                                                                    [(lam WS_ACTUAL_A
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_608
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_608
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_A
                                                                    WS_NEW_RESERVE_A]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_B
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_708
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_B
                                                                    WS_NEW_RESERVE_B]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_762
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_762
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_MINT
                                                                    WS_LP_DELTA]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam voa_outer_p_725
                                                                    [(lam lookup_fn_745
                                                                    [lookup_fn_745
                                                                    voa_outer_p_725])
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
                                                                    (lam lookup_lst_746
                                                                    [(lam lookup_empty_747
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_747
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_748
                                                                    [(lam lookup_key_749
                                                                    [(lam lookup_match_750
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_750
                                                                    (delay
                                                                    [(lam voa_inner_m_726
                                                                    [(lam voa_inner_p_727
                                                                    [(lam lookup_fn_731
                                                                    [lookup_fn_731
                                                                    voa_inner_p_727])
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
                                                                    (lam lookup_lst_732
                                                                    [(lam lookup_empty_733
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_733
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_734
                                                                    [(lam lookup_key_735
                                                                    [(lam lookup_match_736
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_736
                                                                    (delay
                                                                    [(lam voa_amount_d_728
                                                                    [(builtin unIData)
                                                                    voa_amount_d_728])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_734]])
                                                                    (delay
                                                                    [(lam lookup_tail_737
                                                                    [lookup_self
                                                                    lookup_tail_737])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_732]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_735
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_734]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_732]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_732]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_726]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_748]])
                                                                    (delay
                                                                    [(lam lookup_tail_751
                                                                    [lookup_self
                                                                    lookup_tail_751])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_746]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_749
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
                                                                    lookup_head_p_748]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_746]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_746]]))]])
                                                                    [(lam pair_722
                                                                    [(lam txfields_712
                                                                    [(lam tl_713
                                                                    [(lam tl_714
                                                                    [(lam tl_715
                                                                    [(lam tl_716
                                                                    [(lam vom_mint_d_709
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_709])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_716]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_715]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_714]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_713]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_712]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_722]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam pair_701
                                                                    [(lam txfields_695
                                                                    [(lam tl_696
                                                                    [(lam tl_697
                                                                    [(lam sov_outs_d_609
                                                                    [(lam sov_outs_l_610
                                                                    [(lam sov_walker_611
                                                                    [sov_walker_611
                                                                    sov_outs_l_610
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
                                                                    (lam sov_self_612
                                                                    (lam sov_lst_613
                                                                    (lam sov_acc_614
                                                                    [(lam sov_empty_633
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_633
                                                                    (delay
                                                                    sov_acc_614)
                                                                    (delay
                                                                    [(lam sov_head_619
                                                                    [(lam pair_690
                                                                    [(lam sov_toflds_620
                                                                    [(lam sov_addr_621
                                                                    [(lam pair_686
                                                                    [(lam sov_aflds_622
                                                                    [(lam sov_cred_623
                                                                    [(lam sov_cpair_624
                                                                    [(lam sov_ctag_625
                                                                    [(lam sov_isscr_634
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_634
                                                                    (delay
                                                                    [(lam sov_cflds_626
                                                                    [(lam sov_ahash_627
                                                                    [(lam sov_hashe_635
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_635
                                                                    (delay
                                                                    [(lam tl_676
                                                                    [(lam sov_val_628
                                                                    [(lam sov_outer_629
                                                                    [(lam sov_amt_630
                                                                    [(lam sov_acc1_631
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc1_631])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_614
                                                                    sov_amt_630]])
                                                                    [(lam lookup_fn_662
                                                                    [lookup_fn_662
                                                                    sov_outer_629])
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
                                                                    (lam lookup_lst_663
                                                                    [(lam lookup_empty_664
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_664
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_665
                                                                    [(lam lookup_key_666
                                                                    [(lam lookup_match_667
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_667
                                                                    (delay
                                                                    [(lam voa_inner_m_643
                                                                    [(lam voa_inner_p_644
                                                                    [(lam lookup_fn_648
                                                                    [lookup_fn_648
                                                                    voa_inner_p_644])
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
                                                                    (lam lookup_lst_649
                                                                    [(lam lookup_empty_650
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_650
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_651
                                                                    [(lam lookup_key_652
                                                                    [(lam lookup_match_653
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_653
                                                                    (delay
                                                                    [(lam voa_amount_d_645
                                                                    [(builtin unIData)
                                                                    voa_amount_d_645])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_651]])
                                                                    (delay
                                                                    [(lam lookup_tail_654
                                                                    [lookup_self
                                                                    lookup_tail_654])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_649]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_652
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
                                                                    lookup_head_p_651]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_649]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_649]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_643]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_665]])
                                                                    (delay
                                                                    [(lam lookup_tail_668
                                                                    [lookup_self
                                                                    lookup_tail_668])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_663]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_666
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
                                                                    lookup_head_p_665]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_663]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_663]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_628]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_676]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_620]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_627
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_626]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_624]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_625
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_624]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_623]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_622]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_686]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_621]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_620]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_690]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_619]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_613]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_613]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_609]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_697]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_696]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_695]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_701]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(lam pair_601
                                                                    [(lam txfields_595
                                                                    [(lam tl_596
                                                                    [(lam tl_597
                                                                    [(lam sov_outs_d_509
                                                                    [(lam sov_outs_l_510
                                                                    [(lam sov_walker_511
                                                                    [sov_walker_511
                                                                    sov_outs_l_510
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
                                                                    (lam sov_self_512
                                                                    (lam sov_lst_513
                                                                    (lam sov_acc_514
                                                                    [(lam sov_empty_533
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_533
                                                                    (delay
                                                                    sov_acc_514)
                                                                    (delay
                                                                    [(lam sov_head_519
                                                                    [(lam pair_590
                                                                    [(lam sov_toflds_520
                                                                    [(lam sov_addr_521
                                                                    [(lam pair_586
                                                                    [(lam sov_aflds_522
                                                                    [(lam sov_cred_523
                                                                    [(lam sov_cpair_524
                                                                    [(lam sov_ctag_525
                                                                    [(lam sov_isscr_534
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_534
                                                                    (delay
                                                                    [(lam sov_cflds_526
                                                                    [(lam sov_ahash_527
                                                                    [(lam sov_hashe_535
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_535
                                                                    (delay
                                                                    [(lam tl_576
                                                                    [(lam sov_val_528
                                                                    [(lam sov_outer_529
                                                                    [(lam sov_amt_530
                                                                    [(lam sov_acc1_531
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc1_531])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_514
                                                                    sov_amt_530]])
                                                                    [(lam lookup_fn_562
                                                                    [lookup_fn_562
                                                                    sov_outer_529])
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
                                                                    (lam lookup_lst_563
                                                                    [(lam lookup_empty_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_564
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_565
                                                                    [(lam lookup_key_566
                                                                    [(lam lookup_match_567
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_567
                                                                    (delay
                                                                    [(lam voa_inner_m_543
                                                                    [(lam voa_inner_p_544
                                                                    [(lam lookup_fn_548
                                                                    [lookup_fn_548
                                                                    voa_inner_p_544])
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
                                                                    (lam lookup_lst_549
                                                                    [(lam lookup_empty_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_550
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_551
                                                                    [(lam lookup_key_552
                                                                    [(lam lookup_match_553
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_553
                                                                    (delay
                                                                    [(lam voa_amount_d_545
                                                                    [(builtin unIData)
                                                                    voa_amount_d_545])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_551]])
                                                                    (delay
                                                                    [(lam lookup_tail_554
                                                                    [lookup_self
                                                                    lookup_tail_554])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_549]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_552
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
                                                                    lookup_head_p_551]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_549]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_549]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_543]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_565]])
                                                                    (delay
                                                                    [(lam lookup_tail_568
                                                                    [lookup_self
                                                                    lookup_tail_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_563]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_566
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
                                                                    lookup_head_p_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_563]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_563]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_528]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_576]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_520]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_527
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_524]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_525
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_524]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_586]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_520]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_519]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_513]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_513]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_509]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_597]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_596]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_595]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_601]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_445
                                                                    adatum_exp_449]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_443]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_442]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_441]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    txout_440]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_439]])
                                                                    [(builtin unListData)
                                                                    outputs_d_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_487]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_486]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_485]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_491]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_471]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_470]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_468]])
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
                                                                    adatum_l_467]])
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
                                                                    adatum_l_466]])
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
                                                                    POOL_DATUM]]]]]]]]
                                                                    adatum_l_465]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_458
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_459
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_460
                                                                    adatum_l_462]])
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
                                                                    adatum_nil_446]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_LP_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_B]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_A]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_410
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_409]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_407]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_408
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_407]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_406]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_405]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_404]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_403]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_402]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_401]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_400]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_399]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_431]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_429]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_435]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_390
                                                                    [(lam txfields_384
                                                                    [(lam tl_385
                                                                    [(lam tl_386
                                                                    [(lam cto_outs_d_339
                                                                    [(lam cto_outs_l_340
                                                                    [(lam cto_walker_341
                                                                    [cto_walker_341
                                                                    cto_outs_l_340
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
                                                                    (lam cto_self_342
                                                                    (lam cto_lst_343
                                                                    (lam cto_acc_344
                                                                    [(lam cto_empty_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_358
                                                                    (delay
                                                                    cto_acc_344)
                                                                    (delay
                                                                    [(lam cto_head_347
                                                                    [(lam pair_379
                                                                    [(lam cto_toflds_348
                                                                    [(lam cto_addr_349
                                                                    [(lam pair_375
                                                                    [(lam cto_aflds_350
                                                                    [(lam cto_cred_351
                                                                    [(lam cto_cpair_352
                                                                    [(lam cto_ctag_353
                                                                    [(lam cto_isscr_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_359
                                                                    (delay
                                                                    [(lam cto_cflds_354
                                                                    [(lam cto_hash_355
                                                                    [(lam cto_hashe_360
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_360
                                                                    (delay
                                                                    [(lam cto_acc1_356
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc1_356])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_344
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_355
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_352]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_353
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_352]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_375]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_347]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_386]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_384]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_390]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam x_227_int_230
                                                                    [(builtin addInteger)
                                                                    x_227_int_230
                                                                    WS_LP_DELTA])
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
                                                                    [(lam x_219_int_222
                                                                    [(lam y_220_int_223
                                                                    [(builtin addInteger)
                                                                    x_219_int_222
                                                                    y_220_int_223])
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_211_int_214
                                                                    [(lam y_212_int_215
                                                                    [(builtin addInteger)
                                                                    x_211_int_214
                                                                    y_212_int_215])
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
                                                                    POOL_DATUM]]]]]]]]]]]])]))
                                                                    [(lam x_191
                                                                    [(lam y_192_int_194
                                                                    [(builtin divideInteger)
                                                                    x_191
                                                                    y_192_int_194])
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
                                                                    [(lam x_197_int_200
                                                                    [(lam y_198_int_201
                                                                    [(builtin multiplyInteger)
                                                                    x_197_int_200
                                                                    y_198_int_201])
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
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER]]]]]]]])]))
                                                                    [(lam x_178_int_181
                                                                    [(lam y_179_int_182
                                                                    [(builtin multiplyInteger)
                                                                    x_178_int_181
                                                                    y_179_int_182])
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
                                                                    POOL_REDEEMER]]]]]]]])
                                                                    [(lam x_170_int_173
                                                                    [(lam y_171_int_174
                                                                    [(builtin multiplyInteger)
                                                                    x_170_int_173
                                                                    y_171_int_174])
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
                                                                    POOL_REDEEMER]]]]]]])]))]))
                                                                  (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_322
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_322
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
                                                                    [(lam x_232_int_236
                                                                    [(lam gt_result_237
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_237
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_232_int_236]])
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
                                                                    [(lam x_239_int_243
                                                                    [(lam y_240_int_244
                                                                    [(builtin lessThanInteger)
                                                                    y_240_int_244
                                                                    x_239_int_243])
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
                                                                    POOL_DATUM]]]]]]]]]]]]])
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
                                                                    [(lam WS_A_OUT
                                                                    [(lam WS_B_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_276_int_279
                                                                    [(builtin lessThanInteger)
                                                                    WS_A_OUT
                                                                    y_276_int_279])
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_282_int_285
                                                                    [(builtin lessThanInteger)
                                                                    WS_B_OUT
                                                                    y_282_int_285])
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
                                                                    POOL_REDEEMER]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_RESERVE_A
                                                                    [(lam WS_NEW_RESERVE_B
                                                                    [(lam WS_NEW_LP_SUPPLY
                                                                    [(lam WS_EXPECTED_MINT
                                                                    [(lam WS_POOL_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_397
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_397
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_POOL_OUT_COUNT
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam pair_435
                                                                    [(lam txfields_429
                                                                    [(lam tl_430
                                                                    [(lam tl_431
                                                                    [(lam ash_outs_d_399
                                                                    [(lam ash_outs_l_400
                                                                    [(lam ash_out_401
                                                                    [(lam pair_424
                                                                    [(lam ash_out_fields_402
                                                                    [(lam ash_addr_403
                                                                    [(lam ash_addr_pair_404
                                                                    [(lam ash_addr_fields_405
                                                                    [(lam ash_pc_406
                                                                    [(lam ash_pc_pair_407
                                                                    [(lam ash_pc_tag_408
                                                                    [(lam ash_is_script_411
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_411
                                                                    (delay
                                                                    [(lam ash_pc_fields_409
                                                                    [(lam ash_hash_410
                                                                    [(lam ash_hash_eq_412
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_412
                                                                    (delay
                                                                    [(lam adatum_f_458
                                                                    [(lam adatum_f_459
                                                                    [(lam adatum_f_460
                                                                    [(lam adatum_nil_446
                                                                    [(lam adatum_l_462
                                                                    [(lam adatum_l_463
                                                                    [(lam adatum_l_464
                                                                    [(lam adatum_l_465
                                                                    [(lam adatum_l_466
                                                                    [(lam adatum_l_467
                                                                    [(lam adatum_l_468
                                                                    [(lam adatum_l_469
                                                                    [(lam adatum_l_470
                                                                    [(lam adatum_l_471
                                                                    [(lam adatum_exp_449
                                                                    [(lam pair_491
                                                                    [(lam txfields_485
                                                                    [(lam tl_486
                                                                    [(lam tl_487
                                                                    [(lam outputs_d_438
                                                                    [(lam outputs_l_439
                                                                    [(lam txout_440
                                                                    [(lam pair_480
                                                                    [(lam outfields_441
                                                                    [(lam tl_475
                                                                    [(lam tl_476
                                                                    [(lam outdatum_442
                                                                    [(lam dpair_443
                                                                    [(lam dfields_444
                                                                    [(lam adatum_445
                                                                    [(lam eq_450
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_450
                                                                    (delay
                                                                    [(lam WS_ACTUAL_A
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_608
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_608
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_A
                                                                    WS_NEW_RESERVE_A]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_B
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_708
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_708
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ACTUAL_B
                                                                    WS_NEW_RESERVE_B]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_ACTUAL_MINT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_762
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_762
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
                                                                    [(lam voa_outer_p_725
                                                                    [(lam lookup_fn_745
                                                                    [lookup_fn_745
                                                                    voa_outer_p_725])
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
                                                                    (lam lookup_lst_746
                                                                    [(lam lookup_empty_747
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_747
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_748
                                                                    [(lam lookup_key_749
                                                                    [(lam lookup_match_750
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_750
                                                                    (delay
                                                                    [(lam voa_inner_m_726
                                                                    [(lam voa_inner_p_727
                                                                    [(lam lookup_fn_731
                                                                    [lookup_fn_731
                                                                    voa_inner_p_727])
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
                                                                    (lam lookup_lst_732
                                                                    [(lam lookup_empty_733
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_733
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_734
                                                                    [(lam lookup_key_735
                                                                    [(lam lookup_match_736
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_736
                                                                    (delay
                                                                    [(lam voa_amount_d_728
                                                                    [(builtin unIData)
                                                                    voa_amount_d_728])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_734]])
                                                                    (delay
                                                                    [(lam lookup_tail_737
                                                                    [lookup_self
                                                                    lookup_tail_737])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_732]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_735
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
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_734]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_732]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_732]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_726]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_748]])
                                                                    (delay
                                                                    [(lam lookup_tail_751
                                                                    [lookup_self
                                                                    lookup_tail_751])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_746]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_749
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
                                                                    lookup_head_p_748]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_746]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_746]]))]])
                                                                    [(lam pair_722
                                                                    [(lam txfields_712
                                                                    [(lam tl_713
                                                                    [(lam tl_714
                                                                    [(lam tl_715
                                                                    [(lam tl_716
                                                                    [(lam vom_mint_d_709
                                                                    [(builtin unMapData)
                                                                    vom_mint_d_709])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_716]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_715]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_714]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_713]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_712]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_722]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]]])]))
                                                                    [(lam pair_701
                                                                    [(lam txfields_695
                                                                    [(lam tl_696
                                                                    [(lam tl_697
                                                                    [(lam sov_outs_d_609
                                                                    [(lam sov_outs_l_610
                                                                    [(lam sov_walker_611
                                                                    [sov_walker_611
                                                                    sov_outs_l_610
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
                                                                    (lam sov_self_612
                                                                    (lam sov_lst_613
                                                                    (lam sov_acc_614
                                                                    [(lam sov_empty_633
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_633
                                                                    (delay
                                                                    sov_acc_614)
                                                                    (delay
                                                                    [(lam sov_head_619
                                                                    [(lam pair_690
                                                                    [(lam sov_toflds_620
                                                                    [(lam sov_addr_621
                                                                    [(lam pair_686
                                                                    [(lam sov_aflds_622
                                                                    [(lam sov_cred_623
                                                                    [(lam sov_cpair_624
                                                                    [(lam sov_ctag_625
                                                                    [(lam sov_isscr_634
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_634
                                                                    (delay
                                                                    [(lam sov_cflds_626
                                                                    [(lam sov_ahash_627
                                                                    [(lam sov_hashe_635
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_635
                                                                    (delay
                                                                    [(lam tl_676
                                                                    [(lam sov_val_628
                                                                    [(lam sov_outer_629
                                                                    [(lam sov_amt_630
                                                                    [(lam sov_acc1_631
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc1_631])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_614
                                                                    sov_amt_630]])
                                                                    [(lam lookup_fn_662
                                                                    [lookup_fn_662
                                                                    sov_outer_629])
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
                                                                    (lam lookup_lst_663
                                                                    [(lam lookup_empty_664
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_664
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_665
                                                                    [(lam lookup_key_666
                                                                    [(lam lookup_match_667
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_667
                                                                    (delay
                                                                    [(lam voa_inner_m_643
                                                                    [(lam voa_inner_p_644
                                                                    [(lam lookup_fn_648
                                                                    [lookup_fn_648
                                                                    voa_inner_p_644])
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
                                                                    (lam lookup_lst_649
                                                                    [(lam lookup_empty_650
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_650
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_651
                                                                    [(lam lookup_key_652
                                                                    [(lam lookup_match_653
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_653
                                                                    (delay
                                                                    [(lam voa_amount_d_645
                                                                    [(builtin unIData)
                                                                    voa_amount_d_645])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_651]])
                                                                    (delay
                                                                    [(lam lookup_tail_654
                                                                    [lookup_self
                                                                    lookup_tail_654])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_649]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_652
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
                                                                    lookup_head_p_651]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_649]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_649]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_643]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_665]])
                                                                    (delay
                                                                    [(lam lookup_tail_668
                                                                    [lookup_self
                                                                    lookup_tail_668])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_663]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_666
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
                                                                    lookup_head_p_665]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_663]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_663]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_628]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_676]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_620]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_627
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_626]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_624]])
                                                                    (delay
                                                                    [(lam sov_tail_632
                                                                    [sov_self_612
                                                                    sov_tail_632
                                                                    sov_acc_614])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_613]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_625
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_624]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_623]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_622]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_686]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_621]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_620]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_690]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_619]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_613]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_613]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_609]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_697]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_696]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_695]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_701]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])]))
                                                                    [(lam pair_601
                                                                    [(lam txfields_595
                                                                    [(lam tl_596
                                                                    [(lam tl_597
                                                                    [(lam sov_outs_d_509
                                                                    [(lam sov_outs_l_510
                                                                    [(lam sov_walker_511
                                                                    [sov_walker_511
                                                                    sov_outs_l_510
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
                                                                    (lam sov_self_512
                                                                    (lam sov_lst_513
                                                                    (lam sov_acc_514
                                                                    [(lam sov_empty_533
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_533
                                                                    (delay
                                                                    sov_acc_514)
                                                                    (delay
                                                                    [(lam sov_head_519
                                                                    [(lam pair_590
                                                                    [(lam sov_toflds_520
                                                                    [(lam sov_addr_521
                                                                    [(lam pair_586
                                                                    [(lam sov_aflds_522
                                                                    [(lam sov_cred_523
                                                                    [(lam sov_cpair_524
                                                                    [(lam sov_ctag_525
                                                                    [(lam sov_isscr_534
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_534
                                                                    (delay
                                                                    [(lam sov_cflds_526
                                                                    [(lam sov_ahash_527
                                                                    [(lam sov_hashe_535
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_535
                                                                    (delay
                                                                    [(lam tl_576
                                                                    [(lam sov_val_528
                                                                    [(lam sov_outer_529
                                                                    [(lam sov_amt_530
                                                                    [(lam sov_acc1_531
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc1_531])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_514
                                                                    sov_amt_530]])
                                                                    [(lam lookup_fn_562
                                                                    [lookup_fn_562
                                                                    sov_outer_529])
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
                                                                    (lam lookup_lst_563
                                                                    [(lam lookup_empty_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_564
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_565
                                                                    [(lam lookup_key_566
                                                                    [(lam lookup_match_567
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_567
                                                                    (delay
                                                                    [(lam voa_inner_m_543
                                                                    [(lam voa_inner_p_544
                                                                    [(lam lookup_fn_548
                                                                    [lookup_fn_548
                                                                    voa_inner_p_544])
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
                                                                    (lam lookup_lst_549
                                                                    [(lam lookup_empty_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_550
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_551
                                                                    [(lam lookup_key_552
                                                                    [(lam lookup_match_553
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_553
                                                                    (delay
                                                                    [(lam voa_amount_d_545
                                                                    [(builtin unIData)
                                                                    voa_amount_d_545])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_551]])
                                                                    (delay
                                                                    [(lam lookup_tail_554
                                                                    [lookup_self
                                                                    lookup_tail_554])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_549]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_552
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
                                                                    lookup_head_p_551]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_549]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_549]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_543]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_565]])
                                                                    (delay
                                                                    [(lam lookup_tail_568
                                                                    [lookup_self
                                                                    lookup_tail_568])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_563]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_566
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
                                                                    lookup_head_p_565]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_563]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_563]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_528]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_576]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_520]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_527
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_526]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_524]])
                                                                    (delay
                                                                    [(lam sov_tail_532
                                                                    [sov_self_512
                                                                    sov_tail_532
                                                                    sov_acc_514])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_513]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_525
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_524]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_523]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_522]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_586]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_521]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_520]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_590]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_519]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_513]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_513]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_509]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_597]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_596]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_595]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_601]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_445
                                                                    adatum_exp_449]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_444]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_443]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_442]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_476]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_475]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_441]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_480]])
                                                                    [(builtin unConstrData)
                                                                    txout_440]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_439]])
                                                                    [(builtin unListData)
                                                                    outputs_d_438]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_487]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_486]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_485]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_491]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_471]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]
                                                                    adatum_l_470]])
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM]]]]]
                                                                    adatum_l_468]])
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
                                                                    adatum_l_467]])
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
                                                                    adatum_l_466]])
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
                                                                    POOL_DATUM]]]]]]]]
                                                                    adatum_l_465]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_458
                                                                    adatum_l_464]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_459
                                                                    adatum_l_463]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_460
                                                                    adatum_l_462]])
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
                                                                    adatum_nil_446]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NEW_LP_SUPPLY]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_B]])
                                                                    [(builtin iData)
                                                                    WS_NEW_RESERVE_A]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_410
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_409]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_407]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_408
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_407]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_406]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_405]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_404]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_403]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_402]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_424]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_401]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_400]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_399]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_431]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_430]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_429]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_435]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]])]))
                                                                    [(lam pair_390
                                                                    [(lam txfields_384
                                                                    [(lam tl_385
                                                                    [(lam tl_386
                                                                    [(lam cto_outs_d_339
                                                                    [(lam cto_outs_l_340
                                                                    [(lam cto_walker_341
                                                                    [cto_walker_341
                                                                    cto_outs_l_340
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
                                                                    (lam cto_self_342
                                                                    (lam cto_lst_343
                                                                    (lam cto_acc_344
                                                                    [(lam cto_empty_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_358
                                                                    (delay
                                                                    cto_acc_344)
                                                                    (delay
                                                                    [(lam cto_head_347
                                                                    [(lam pair_379
                                                                    [(lam cto_toflds_348
                                                                    [(lam cto_addr_349
                                                                    [(lam pair_375
                                                                    [(lam cto_aflds_350
                                                                    [(lam cto_cred_351
                                                                    [(lam cto_cpair_352
                                                                    [(lam cto_ctag_353
                                                                    [(lam cto_isscr_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_359
                                                                    (delay
                                                                    [(lam cto_cflds_354
                                                                    [(lam cto_hash_355
                                                                    [(lam cto_hashe_360
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_360
                                                                    (delay
                                                                    [(lam cto_acc1_356
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc1_356])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_344
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_355
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_354]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_352]])
                                                                    (delay
                                                                    [(lam cto_tail_357
                                                                    [cto_self_342
                                                                    cto_tail_357
                                                                    cto_acc_344])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_343]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_353
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_352]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_375]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_349]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_348]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_379]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_347]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_343]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_343]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_339]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_386]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_384]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_390]])
                                                                    [(builtin unConstrData)
                                                                    POOL_CONTEXT]]])
                                                                    [(lam y_309_int_311
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    y_309_int_311])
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
                                                                    [(lam x_294_int_297
                                                                    [(builtin subtractInteger)
                                                                    x_294_int_297
                                                                    WS_B_OUT])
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
                                                                    [(lam x_288_int_291
                                                                    [(builtin subtractInteger)
                                                                    x_288_int_291
                                                                    WS_A_OUT])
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
                                                                    POOL_DATUM]]]]]]]]]]]])]))]))
                                                                    [(lam x_262
                                                                    [(lam y_263_int_265
                                                                    [(builtin divideInteger)
                                                                    x_262
                                                                    y_263_int_265])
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
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_268_int_271
                                                                    [(lam y_269_int_272
                                                                    [(builtin multiplyInteger)
                                                                    x_268_int_271
                                                                    y_269_int_272])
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
                                                                    POOL_REDEEMER]]]]]]]])
                                                                    [(lam x_248
                                                                    [(lam y_249_int_251
                                                                    [(builtin divideInteger)
                                                                    x_248
                                                                    y_249_int_251])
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
                                                                    POOL_DATUM]]]]]]]]]]]]])
                                                                    [(lam x_254_int_257
                                                                    [(lam y_255_int_258
                                                                    [(builtin multiplyInteger)
                                                                    x_254_int_257
                                                                    y_255_int_258])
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
                                                                    POOL_REDEEMER]]]]]]]])]))]))
                                                                    (delay
                                                                    (error))]))]))]))]))
                                                 [(lam y_315_int_317
                                                    [(builtin subtractInteger)
                                                      (con integer 10000)
                                                      y_315_int_317])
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