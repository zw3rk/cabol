(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam POSITION_CONTEXT
           [(lam v3_ctx_tail1
              [(lam POSITION_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam POSITION_DATUM
                                            [(lam POOL_SCRIPT
                                               [(lam ORACLE_SCRIPT
                                                  [(lam WS_NOW
                                                     [(lam WS_ELAPSED
                                                        (force
                                                          [(force
                                                             (builtin ifThenElse))
                                                            [(builtin lessThanInteger)
                                                              WS_ELAPSED
                                                              (con integer 0)]
                                                            (delay (error))
                                                            (delay
                                                              [(lam WS_INTEREST
                                                                 [(lam WS_ACCRUED
                                                                    [(lam WS_PRICE
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_562
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_562
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_PRICE]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_576
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_576
                                                                    (con integer 0)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]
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
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_636
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_636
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
                                                                    [(lam pair_674
                                                                    [(lam txfields_668
                                                                    [(lam tl_669
                                                                    [(lam tl_670
                                                                    [(lam ash_outs_d_638
                                                                    [(lam ash_outs_l_639
                                                                    [(lam ash_out_640
                                                                    [(lam pair_663
                                                                    [(lam ash_out_fields_641
                                                                    [(lam ash_addr_642
                                                                    [(lam ash_addr_pair_643
                                                                    [(lam ash_addr_fields_644
                                                                    [(lam ash_pc_645
                                                                    [(lam ash_pc_pair_646
                                                                    [(lam ash_pc_tag_647
                                                                    [(lam ash_is_script_650
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_650
                                                                    (delay
                                                                    [(lam ash_pc_fields_648
                                                                    [(lam ash_hash_649
                                                                    [(lam ash_hash_eq_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_651
                                                                    (delay
                                                                    [(lam adatum_f_695
                                                                    [(lam adatum_f_696
                                                                    [(lam adatum_f_697
                                                                    [(lam adatum_nil_685
                                                                    [(lam adatum_l_701
                                                                    [(lam adatum_l_702
                                                                    [(lam adatum_l_703
                                                                    [(lam adatum_l_704
                                                                    [(lam adatum_l_705
                                                                    [(lam adatum_l_706
                                                                    [(lam adatum_l_707
                                                                    [(lam adatum_l_708
                                                                    [(lam adatum_l_709
                                                                    [(lam adatum_l_710
                                                                    [(lam adatum_exp_688
                                                                    [(lam pair_730
                                                                    [(lam txfields_724
                                                                    [(lam tl_725
                                                                    [(lam tl_726
                                                                    [(lam outputs_d_677
                                                                    [(lam outputs_l_678
                                                                    [(lam txout_679
                                                                    [(lam pair_719
                                                                    [(lam outfields_680
                                                                    [(lam tl_714
                                                                    [(lam tl_715
                                                                    [(lam outdatum_681
                                                                    [(lam dpair_682
                                                                    [(lam dfields_683
                                                                    [(lam adatum_684
                                                                    [(lam eq_689
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_689
                                                                    (delay
                                                                    [(lam WS_COLLAT_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_847
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_847
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_COLLAT_AT_OUT
                                                                    WS_NEW_COLLATERAL]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_840
                                                                    [(lam txfields_834
                                                                    [(lam tl_835
                                                                    [(lam tl_836
                                                                    [(lam sov_outs_d_748
                                                                    [(lam sov_outs_l_749
                                                                    [(lam sov_walker_750
                                                                    [sov_walker_750
                                                                    sov_outs_l_749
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
                                                                    (lam sov_self_751
                                                                    (lam sov_lst_752
                                                                    (lam sov_acc_753
                                                                    [(lam sov_empty_772
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_772
                                                                    (delay
                                                                    sov_acc_753)
                                                                    (delay
                                                                    [(lam sov_head_758
                                                                    [(lam pair_829
                                                                    [(lam sov_toflds_759
                                                                    [(lam sov_addr_760
                                                                    [(lam pair_825
                                                                    [(lam sov_aflds_761
                                                                    [(lam sov_cred_762
                                                                    [(lam sov_cpair_763
                                                                    [(lam sov_ctag_764
                                                                    [(lam sov_isscr_773
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_773
                                                                    (delay
                                                                    [(lam sov_cflds_765
                                                                    [(lam sov_ahash_766
                                                                    [(lam sov_hashe_774
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_774
                                                                    (delay
                                                                    [(lam tl_815
                                                                    [(lam sov_val_767
                                                                    [(lam sov_outer_768
                                                                    [(lam sov_amt_769
                                                                    [(lam sov_acc1_770
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc1_770])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_753
                                                                    sov_amt_769]])
                                                                    [(lam lookup_fn_801
                                                                    [lookup_fn_801
                                                                    sov_outer_768])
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
                                                                    (lam lookup_lst_802
                                                                    [(lam lookup_empty_803
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_803
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_804
                                                                    [(lam lookup_key_805
                                                                    [(lam lookup_match_806
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_806
                                                                    (delay
                                                                    [(lam voa_inner_m_782
                                                                    [(lam voa_inner_p_783
                                                                    [(lam lookup_fn_787
                                                                    [lookup_fn_787
                                                                    voa_inner_p_783])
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
                                                                    (lam lookup_lst_788
                                                                    [(lam lookup_empty_789
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_789
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_790
                                                                    [(lam lookup_key_791
                                                                    [(lam lookup_match_792
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_792
                                                                    (delay
                                                                    [(lam voa_amount_d_784
                                                                    [(builtin unIData)
                                                                    voa_amount_d_784])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_790]])
                                                                    (delay
                                                                    [(lam lookup_tail_793
                                                                    [lookup_self
                                                                    lookup_tail_793])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_788]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_791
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_790]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_788]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_788]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_782]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_804]])
                                                                    (delay
                                                                    [(lam lookup_tail_807
                                                                    [lookup_self
                                                                    lookup_tail_807])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_802]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_805
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_804]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_802]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_802]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_767]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_815]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_759]])
                                                                    (delay
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc_753])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_766
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_765]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_763]])
                                                                    (delay
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc_753])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_764
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_763]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_762]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_761]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_825]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_760]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_759]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_829]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_758]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_752]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_752]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_748]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_836]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_835]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_834]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_840]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_684
                                                                    adatum_exp_688]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_683]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_682]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_715]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_714]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_680]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_719]])
                                                                    [(builtin unConstrData)
                                                                    txout_679]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_678]])
                                                                    [(builtin unListData)
                                                                    outputs_d_677]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_726]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_725]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_724]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_730]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_710]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]
                                                                    adatum_l_709]])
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
                                                                    POSITION_DATUM]]]]
                                                                    adatum_l_708]])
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
                                                                    POSITION_DATUM]]]]]
                                                                    adatum_l_707]])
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
                                                                    POSITION_DATUM]]]]]]
                                                                    adatum_l_706]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_695
                                                                    adatum_l_705]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_696
                                                                    adatum_l_704]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_697
                                                                    adatum_l_703]])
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
                                                                    POSITION_DATUM]]]]]]]]]]
                                                                    adatum_l_702]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]
                                                                    adatum_l_701]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]
                                                                    adatum_nil_685]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NOW]])
                                                                    [(builtin iData)
                                                                    WS_ACCRUED]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_649
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_648]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_646]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_647
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_646]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_645]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_644]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_643]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_642]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_641]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_663]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_640]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_639]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_670]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_669]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_668]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_674]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])]))
                                                                    [(lam pair_629
                                                                    [(lam txfields_623
                                                                    [(lam tl_624
                                                                    [(lam tl_625
                                                                    [(lam cto_outs_d_578
                                                                    [(lam cto_outs_l_579
                                                                    [(lam cto_walker_580
                                                                    [cto_walker_580
                                                                    cto_outs_l_579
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
                                                                    (lam cto_self_581
                                                                    (lam cto_lst_582
                                                                    (lam cto_acc_583
                                                                    [(lam cto_empty_597
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_597
                                                                    (delay
                                                                    cto_acc_583)
                                                                    (delay
                                                                    [(lam cto_head_586
                                                                    [(lam pair_618
                                                                    [(lam cto_toflds_587
                                                                    [(lam cto_addr_588
                                                                    [(lam pair_614
                                                                    [(lam cto_aflds_589
                                                                    [(lam cto_cred_590
                                                                    [(lam cto_cpair_591
                                                                    [(lam cto_ctag_592
                                                                    [(lam cto_isscr_598
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_598
                                                                    (delay
                                                                    [(lam cto_cflds_593
                                                                    [(lam cto_hash_594
                                                                    [(lam cto_hashe_599
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_599
                                                                    (delay
                                                                    [(lam cto_acc1_595
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc1_595])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_583
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc_583])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_594
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_593]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_591]])
                                                                    (delay
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc_583])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_592
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_591]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_590]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_589]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_614]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_587]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_618]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_586]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_582]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_582]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_578]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_625]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_624]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_623]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_629]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    [(lam x_9_int_12
                                                                    [(lam y_10_int_13
                                                                    [(builtin addInteger)
                                                                    x_9_int_12
                                                                    y_10_int_13])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]])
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
                                                                    POSITION_DATUM]]]]]]]]]])]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_571
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_571
                                                                    (con integer 1)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_16_int_20
                                                                    [(lam gt_result_21
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_21
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_16_int_20]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_23_int_27
                                                                    [(builtin lessThanInteger)
                                                                    WS_ACCRUED
                                                                    x_23_int_27])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_AUTHORITY_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_129_int_132
                                                                    [(builtin lessThanInteger)
                                                                    WS_AUTHORITY_PAID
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
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL_uw_134
                                                                    [(lam WS_NEW_DEBT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_636
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_636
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
                                                                    [(lam pair_674
                                                                    [(lam txfields_668
                                                                    [(lam tl_669
                                                                    [(lam tl_670
                                                                    [(lam ash_outs_d_638
                                                                    [(lam ash_outs_l_639
                                                                    [(lam ash_out_640
                                                                    [(lam pair_663
                                                                    [(lam ash_out_fields_641
                                                                    [(lam ash_addr_642
                                                                    [(lam ash_addr_pair_643
                                                                    [(lam ash_addr_fields_644
                                                                    [(lam ash_pc_645
                                                                    [(lam ash_pc_pair_646
                                                                    [(lam ash_pc_tag_647
                                                                    [(lam ash_is_script_650
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_650
                                                                    (delay
                                                                    [(lam ash_pc_fields_648
                                                                    [(lam ash_hash_649
                                                                    [(lam ash_hash_eq_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_651
                                                                    (delay
                                                                    [(lam adatum_f_695
                                                                    [(lam adatum_f_696
                                                                    [(lam adatum_f_697
                                                                    [(lam adatum_nil_685
                                                                    [(lam adatum_l_701
                                                                    [(lam adatum_l_702
                                                                    [(lam adatum_l_703
                                                                    [(lam adatum_l_704
                                                                    [(lam adatum_l_705
                                                                    [(lam adatum_l_706
                                                                    [(lam adatum_l_707
                                                                    [(lam adatum_l_708
                                                                    [(lam adatum_l_709
                                                                    [(lam adatum_l_710
                                                                    [(lam adatum_exp_688
                                                                    [(lam pair_730
                                                                    [(lam txfields_724
                                                                    [(lam tl_725
                                                                    [(lam tl_726
                                                                    [(lam outputs_d_677
                                                                    [(lam outputs_l_678
                                                                    [(lam txout_679
                                                                    [(lam pair_719
                                                                    [(lam outfields_680
                                                                    [(lam tl_714
                                                                    [(lam tl_715
                                                                    [(lam outdatum_681
                                                                    [(lam dpair_682
                                                                    [(lam dfields_683
                                                                    [(lam adatum_684
                                                                    [(lam eq_689
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_689
                                                                    (delay
                                                                    [(lam WS_COLLAT_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_847
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_847
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_COLLAT_AT_OUT
                                                                    WS_NEW_COLLATERAL_uw_134]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_840
                                                                    [(lam txfields_834
                                                                    [(lam tl_835
                                                                    [(lam tl_836
                                                                    [(lam sov_outs_d_748
                                                                    [(lam sov_outs_l_749
                                                                    [(lam sov_walker_750
                                                                    [sov_walker_750
                                                                    sov_outs_l_749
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
                                                                    (lam sov_self_751
                                                                    (lam sov_lst_752
                                                                    (lam sov_acc_753
                                                                    [(lam sov_empty_772
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_772
                                                                    (delay
                                                                    sov_acc_753)
                                                                    (delay
                                                                    [(lam sov_head_758
                                                                    [(lam pair_829
                                                                    [(lam sov_toflds_759
                                                                    [(lam sov_addr_760
                                                                    [(lam pair_825
                                                                    [(lam sov_aflds_761
                                                                    [(lam sov_cred_762
                                                                    [(lam sov_cpair_763
                                                                    [(lam sov_ctag_764
                                                                    [(lam sov_isscr_773
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_773
                                                                    (delay
                                                                    [(lam sov_cflds_765
                                                                    [(lam sov_ahash_766
                                                                    [(lam sov_hashe_774
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_774
                                                                    (delay
                                                                    [(lam tl_815
                                                                    [(lam sov_val_767
                                                                    [(lam sov_outer_768
                                                                    [(lam sov_amt_769
                                                                    [(lam sov_acc1_770
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc1_770])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_753
                                                                    sov_amt_769]])
                                                                    [(lam lookup_fn_801
                                                                    [lookup_fn_801
                                                                    sov_outer_768])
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
                                                                    (lam lookup_lst_802
                                                                    [(lam lookup_empty_803
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_803
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_804
                                                                    [(lam lookup_key_805
                                                                    [(lam lookup_match_806
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_806
                                                                    (delay
                                                                    [(lam voa_inner_m_782
                                                                    [(lam voa_inner_p_783
                                                                    [(lam lookup_fn_787
                                                                    [lookup_fn_787
                                                                    voa_inner_p_783])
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
                                                                    (lam lookup_lst_788
                                                                    [(lam lookup_empty_789
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_789
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_790
                                                                    [(lam lookup_key_791
                                                                    [(lam lookup_match_792
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_792
                                                                    (delay
                                                                    [(lam voa_amount_d_784
                                                                    [(builtin unIData)
                                                                    voa_amount_d_784])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_790]])
                                                                    (delay
                                                                    [(lam lookup_tail_793
                                                                    [lookup_self
                                                                    lookup_tail_793])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_788]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_791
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_790]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_788]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_788]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_782]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_804]])
                                                                    (delay
                                                                    [(lam lookup_tail_807
                                                                    [lookup_self
                                                                    lookup_tail_807])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_802]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_805
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_804]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_802]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_802]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_767]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_815]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_759]])
                                                                    (delay
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc_753])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_766
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_765]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_763]])
                                                                    (delay
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc_753])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_764
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_763]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_762]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_761]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_825]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_760]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_759]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_829]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_758]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_752]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_752]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_748]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_836]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_835]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_834]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_840]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_684
                                                                    adatum_exp_688]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_683]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_682]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_715]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_714]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_680]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_719]])
                                                                    [(builtin unConstrData)
                                                                    txout_679]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_678]])
                                                                    [(builtin unListData)
                                                                    outputs_d_677]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_726]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_725]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_724]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_730]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_710]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]
                                                                    adatum_l_709]])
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
                                                                    POSITION_DATUM]]]]
                                                                    adatum_l_708]])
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
                                                                    POSITION_DATUM]]]]]
                                                                    adatum_l_707]])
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
                                                                    POSITION_DATUM]]]]]]
                                                                    adatum_l_706]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_695
                                                                    adatum_l_705]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_696
                                                                    adatum_l_704]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_697
                                                                    adatum_l_703]])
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
                                                                    POSITION_DATUM]]]]]]]]]]
                                                                    adatum_l_702]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]
                                                                    adatum_l_701]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]
                                                                    adatum_nil_685]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NOW]])
                                                                    [(builtin iData)
                                                                    WS_NEW_DEBT]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL_uw_134]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_649
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_648]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_646]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_647
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_646]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_645]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_644]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_643]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_642]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_641]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_663]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_640]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_639]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_670]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_669]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_668]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_674]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])]))
                                                                    [(lam pair_629
                                                                    [(lam txfields_623
                                                                    [(lam tl_624
                                                                    [(lam tl_625
                                                                    [(lam cto_outs_d_578
                                                                    [(lam cto_outs_l_579
                                                                    [(lam cto_walker_580
                                                                    [cto_walker_580
                                                                    cto_outs_l_579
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
                                                                    (lam cto_self_581
                                                                    (lam cto_lst_582
                                                                    (lam cto_acc_583
                                                                    [(lam cto_empty_597
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_597
                                                                    (delay
                                                                    cto_acc_583)
                                                                    (delay
                                                                    [(lam cto_head_586
                                                                    [(lam pair_618
                                                                    [(lam cto_toflds_587
                                                                    [(lam cto_addr_588
                                                                    [(lam pair_614
                                                                    [(lam cto_aflds_589
                                                                    [(lam cto_cred_590
                                                                    [(lam cto_cpair_591
                                                                    [(lam cto_ctag_592
                                                                    [(lam cto_isscr_598
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_598
                                                                    (delay
                                                                    [(lam cto_cflds_593
                                                                    [(lam cto_hash_594
                                                                    [(lam cto_hashe_599
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_599
                                                                    (delay
                                                                    [(lam cto_acc1_595
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc1_595])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_583
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc_583])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_594
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_593]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_591]])
                                                                    (delay
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc_583])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_592
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_591]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_590]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_589]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_614]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_587]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_618]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_586]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_582]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_582]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_578]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_625]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_624]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_623]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_629]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    [(lam y_138_int_140
                                                                    [(builtin subtractInteger)
                                                                    WS_ACCRUED
                                                                    y_138_int_140])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]])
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
                                                                    POSITION_DATUM]]]]]]]]])]))
                                                                    [(lam vpp_policy_b_41
                                                                    [(lam vpp_name_b_42
                                                                    [(lam pair_125
                                                                    [(lam txfields_119
                                                                    [(lam tl_120
                                                                    [(lam tl_121
                                                                    [(lam vpp_outs_d_33
                                                                    [(lam vpp_outs_l_34
                                                                    [(lam vpp_walker_35
                                                                    [vpp_walker_35
                                                                    vpp_outs_l_34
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
                                                                    (lam vpp_self_36
                                                                    (lam vpp_lst_37
                                                                    (lam vpp_acc_38
                                                                    [(lam vpp_empty_57
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_57
                                                                    (delay
                                                                    vpp_acc_38)
                                                                    (delay
                                                                    [(lam vpp_head_43
                                                                    [(lam pair_114
                                                                    [(lam vpp_oflds_44
                                                                    [(lam vpp_addr_45
                                                                    [(lam pair_110
                                                                    [(lam vpp_aflds_46
                                                                    [(lam vpp_cred_47
                                                                    [(lam vpp_cpair_48
                                                                    [(lam vpp_ctag_49
                                                                    [(lam vpp_ispk_58
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_58
                                                                    (delay
                                                                    [(lam vpp_cflds_50
                                                                    [(lam vpp_apkh_51
                                                                    [(lam vpp_match_59
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_59
                                                                    (delay
                                                                    [(lam tl_100
                                                                    [(lam vpp_val_52
                                                                    [(lam vpp_outer_53
                                                                    [(lam vpp_amt_54
                                                                    [(lam vpp_acc1_55
                                                                    [(lam vpp_tail_56
                                                                    [vpp_self_36
                                                                    vpp_tail_56
                                                                    vpp_acc1_55])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_37]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_38
                                                                    vpp_amt_54]])
                                                                    [(lam lookup_fn_86
                                                                    [lookup_fn_86
                                                                    vpp_outer_53])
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
                                                                    (lam lookup_lst_87
                                                                    [(lam lookup_empty_88
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_88
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_89
                                                                    [(lam lookup_key_90
                                                                    [(lam lookup_match_91
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_91
                                                                    (delay
                                                                    [(lam voa_inner_m_67
                                                                    [(lam voa_inner_p_68
                                                                    [(lam lookup_fn_72
                                                                    [lookup_fn_72
                                                                    voa_inner_p_68])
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
                                                                    (lam lookup_lst_73
                                                                    [(lam lookup_empty_74
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_74
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_75
                                                                    [(lam lookup_key_76
                                                                    [(lam lookup_match_77
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_77
                                                                    (delay
                                                                    [(lam voa_amount_d_69
                                                                    [(builtin unIData)
                                                                    voa_amount_d_69])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_75]])
                                                                    (delay
                                                                    [(lam lookup_tail_78
                                                                    [lookup_self
                                                                    lookup_tail_78])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_73]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_76
                                                                    vpp_name_b_42]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_75]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_73]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_73]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_67]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_89]])
                                                                    (delay
                                                                    [(lam lookup_tail_92
                                                                    [lookup_self
                                                                    lookup_tail_92])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_87]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_90
                                                                    vpp_policy_b_41]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_89]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_87]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_87]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_52]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_100]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_44]])
                                                                    (delay
                                                                    [(lam vpp_tail_56
                                                                    [vpp_self_36
                                                                    vpp_tail_56
                                                                    vpp_acc_38])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_37]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_51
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
                                                                    POSITION_DATUM]]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_50]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_48]])
                                                                    (delay
                                                                    [(lam vpp_tail_56
                                                                    [vpp_self_36
                                                                    vpp_tail_56
                                                                    vpp_acc_38])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_37]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_49
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_48]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_47]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_46]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_110]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_45]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_44]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_114]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_43]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_37]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_37]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_33]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_121]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_120]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_119]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_125]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_566
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_566
                                                                    (con integer 2)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_142_int_146
                                                                    [(lam gt_result_147
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_147
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_142_int_146]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_149_int_153
                                                                    [(builtin lessThanInteger)
                                                                    WS_ACCRUED
                                                                    x_149_int_153])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_COLLAT_VALUE
                                                                    [(lam WS_HEALTH_LHS
                                                                    [(lam WS_HEALTH_RHS
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam gt_result_175
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_175
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    WS_HEALTH_RHS
                                                                    WS_HEALTH_LHS]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_AUTHORITY_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_276_int_279
                                                                    [(builtin lessThanInteger)
                                                                    WS_AUTHORITY_PAID
                                                                    y_276_int_279])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_BONUS
                                                                    [(lam WS_SEIZE_VALUE
                                                                    [(lam WS_SEIZED_COLLAT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_304_int_307
                                                                    [(builtin lessThanInteger)
                                                                    y_304_int_307
                                                                    WS_SEIZED_COLLAT])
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
                                                                    POSITION_DATUM]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LIQUIDATOR_RECV
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_LIQUIDATOR_RECV
                                                                    WS_SEIZED_COLLAT]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_COLLATERAL
                                                                    [(lam WS_NEW_DEBT
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_636
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_636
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
                                                                    [(lam pair_674
                                                                    [(lam txfields_668
                                                                    [(lam tl_669
                                                                    [(lam tl_670
                                                                    [(lam ash_outs_d_638
                                                                    [(lam ash_outs_l_639
                                                                    [(lam ash_out_640
                                                                    [(lam pair_663
                                                                    [(lam ash_out_fields_641
                                                                    [(lam ash_addr_642
                                                                    [(lam ash_addr_pair_643
                                                                    [(lam ash_addr_fields_644
                                                                    [(lam ash_pc_645
                                                                    [(lam ash_pc_pair_646
                                                                    [(lam ash_pc_tag_647
                                                                    [(lam ash_is_script_650
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_650
                                                                    (delay
                                                                    [(lam ash_pc_fields_648
                                                                    [(lam ash_hash_649
                                                                    [(lam ash_hash_eq_651
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_651
                                                                    (delay
                                                                    [(lam adatum_f_695
                                                                    [(lam adatum_f_696
                                                                    [(lam adatum_f_697
                                                                    [(lam adatum_nil_685
                                                                    [(lam adatum_l_701
                                                                    [(lam adatum_l_702
                                                                    [(lam adatum_l_703
                                                                    [(lam adatum_l_704
                                                                    [(lam adatum_l_705
                                                                    [(lam adatum_l_706
                                                                    [(lam adatum_l_707
                                                                    [(lam adatum_l_708
                                                                    [(lam adatum_l_709
                                                                    [(lam adatum_l_710
                                                                    [(lam adatum_exp_688
                                                                    [(lam pair_730
                                                                    [(lam txfields_724
                                                                    [(lam tl_725
                                                                    [(lam tl_726
                                                                    [(lam outputs_d_677
                                                                    [(lam outputs_l_678
                                                                    [(lam txout_679
                                                                    [(lam pair_719
                                                                    [(lam outfields_680
                                                                    [(lam tl_714
                                                                    [(lam tl_715
                                                                    [(lam outdatum_681
                                                                    [(lam dpair_682
                                                                    [(lam dfields_683
                                                                    [(lam adatum_684
                                                                    [(lam eq_689
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_689
                                                                    (delay
                                                                    [(lam WS_COLLAT_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_847
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_847
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_COLLAT_AT_OUT
                                                                    WS_NEW_COLLATERAL]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_840
                                                                    [(lam txfields_834
                                                                    [(lam tl_835
                                                                    [(lam tl_836
                                                                    [(lam sov_outs_d_748
                                                                    [(lam sov_outs_l_749
                                                                    [(lam sov_walker_750
                                                                    [sov_walker_750
                                                                    sov_outs_l_749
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
                                                                    (lam sov_self_751
                                                                    (lam sov_lst_752
                                                                    (lam sov_acc_753
                                                                    [(lam sov_empty_772
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_772
                                                                    (delay
                                                                    sov_acc_753)
                                                                    (delay
                                                                    [(lam sov_head_758
                                                                    [(lam pair_829
                                                                    [(lam sov_toflds_759
                                                                    [(lam sov_addr_760
                                                                    [(lam pair_825
                                                                    [(lam sov_aflds_761
                                                                    [(lam sov_cred_762
                                                                    [(lam sov_cpair_763
                                                                    [(lam sov_ctag_764
                                                                    [(lam sov_isscr_773
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_773
                                                                    (delay
                                                                    [(lam sov_cflds_765
                                                                    [(lam sov_ahash_766
                                                                    [(lam sov_hashe_774
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_774
                                                                    (delay
                                                                    [(lam tl_815
                                                                    [(lam sov_val_767
                                                                    [(lam sov_outer_768
                                                                    [(lam sov_amt_769
                                                                    [(lam sov_acc1_770
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc1_770])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_753
                                                                    sov_amt_769]])
                                                                    [(lam lookup_fn_801
                                                                    [lookup_fn_801
                                                                    sov_outer_768])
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
                                                                    (lam lookup_lst_802
                                                                    [(lam lookup_empty_803
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_803
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_804
                                                                    [(lam lookup_key_805
                                                                    [(lam lookup_match_806
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_806
                                                                    (delay
                                                                    [(lam voa_inner_m_782
                                                                    [(lam voa_inner_p_783
                                                                    [(lam lookup_fn_787
                                                                    [lookup_fn_787
                                                                    voa_inner_p_783])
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
                                                                    (lam lookup_lst_788
                                                                    [(lam lookup_empty_789
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_789
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_790
                                                                    [(lam lookup_key_791
                                                                    [(lam lookup_match_792
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_792
                                                                    (delay
                                                                    [(lam voa_amount_d_784
                                                                    [(builtin unIData)
                                                                    voa_amount_d_784])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_790]])
                                                                    (delay
                                                                    [(lam lookup_tail_793
                                                                    [lookup_self
                                                                    lookup_tail_793])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_788]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_791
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_790]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_788]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_788]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_782]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_804]])
                                                                    (delay
                                                                    [(lam lookup_tail_807
                                                                    [lookup_self
                                                                    lookup_tail_807])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_802]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_805
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_804]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_802]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_802]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_767]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_815]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_759]])
                                                                    (delay
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc_753])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_766
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_765]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_763]])
                                                                    (delay
                                                                    [(lam sov_tail_771
                                                                    [sov_self_751
                                                                    sov_tail_771
                                                                    sov_acc_753])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_752]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_764
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_763]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_762]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_761]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_825]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_760]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_759]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_829]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_758]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_752]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_752]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_748]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_836]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_835]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_834]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_840]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_684
                                                                    adatum_exp_688]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_683]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_682]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_681]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_715]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_714]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_680]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_719]])
                                                                    [(builtin unConstrData)
                                                                    txout_679]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_678]])
                                                                    [(builtin unListData)
                                                                    outputs_d_677]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_726]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_725]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_724]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_730]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_710]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]
                                                                    adatum_l_709]])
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
                                                                    POSITION_DATUM]]]]
                                                                    adatum_l_708]])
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
                                                                    POSITION_DATUM]]]]]
                                                                    adatum_l_707]])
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
                                                                    POSITION_DATUM]]]]]]
                                                                    adatum_l_706]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_695
                                                                    adatum_l_705]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_696
                                                                    adatum_l_704]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_697
                                                                    adatum_l_703]])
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
                                                                    POSITION_DATUM]]]]]]]]]]
                                                                    adatum_l_702]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]
                                                                    adatum_l_701]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]
                                                                    adatum_nil_685]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin iData)
                                                                    WS_NOW]])
                                                                    [(builtin iData)
                                                                    WS_NEW_DEBT]])
                                                                    [(builtin iData)
                                                                    WS_NEW_COLLATERAL]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_649
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_648]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_646]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_647
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_646]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_645]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_644]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_643]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_642]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_641]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_663]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_640]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_639]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_638]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_670]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_669]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_668]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_674]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])]))
                                                                    [(lam pair_629
                                                                    [(lam txfields_623
                                                                    [(lam tl_624
                                                                    [(lam tl_625
                                                                    [(lam cto_outs_d_578
                                                                    [(lam cto_outs_l_579
                                                                    [(lam cto_walker_580
                                                                    [cto_walker_580
                                                                    cto_outs_l_579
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
                                                                    (lam cto_self_581
                                                                    (lam cto_lst_582
                                                                    (lam cto_acc_583
                                                                    [(lam cto_empty_597
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_597
                                                                    (delay
                                                                    cto_acc_583)
                                                                    (delay
                                                                    [(lam cto_head_586
                                                                    [(lam pair_618
                                                                    [(lam cto_toflds_587
                                                                    [(lam cto_addr_588
                                                                    [(lam pair_614
                                                                    [(lam cto_aflds_589
                                                                    [(lam cto_cred_590
                                                                    [(lam cto_cpair_591
                                                                    [(lam cto_ctag_592
                                                                    [(lam cto_isscr_598
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_598
                                                                    (delay
                                                                    [(lam cto_cflds_593
                                                                    [(lam cto_hash_594
                                                                    [(lam cto_hashe_599
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_599
                                                                    (delay
                                                                    [(lam cto_acc1_595
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc1_595])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_583
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc_583])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_594
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_593]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_591]])
                                                                    (delay
                                                                    [(lam cto_tail_596
                                                                    [cto_self_581
                                                                    cto_tail_596
                                                                    cto_acc_583])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_582]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_592
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_591]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_590]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_589]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_614]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_588]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_587]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_618]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_586]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_582]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_582]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_578]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_625]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_624]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_623]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_629]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                    [(lam y_416_int_418
                                                                    [(builtin subtractInteger)
                                                                    WS_ACCRUED
                                                                    y_416_int_418])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]])
                                                                    [(lam x_409_int_412
                                                                    [(builtin subtractInteger)
                                                                    x_409_int_412
                                                                    WS_SEIZED_COLLAT])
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
                                                                    POSITION_DATUM]]]]]]]]]])]))
                                                                    [(lam pair_401
                                                                    [(lam txfields_395
                                                                    [(lam tl_396
                                                                    [(lam tl_397
                                                                    [(lam vpp_outs_d_309
                                                                    [(lam vpp_outs_l_310
                                                                    [(lam vpp_walker_311
                                                                    [vpp_walker_311
                                                                    vpp_outs_l_310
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
                                                                    (lam vpp_self_312
                                                                    (lam vpp_lst_313
                                                                    (lam vpp_acc_314
                                                                    [(lam vpp_empty_333
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_333
                                                                    (delay
                                                                    vpp_acc_314)
                                                                    (delay
                                                                    [(lam vpp_head_319
                                                                    [(lam pair_390
                                                                    [(lam vpp_oflds_320
                                                                    [(lam vpp_addr_321
                                                                    [(lam pair_386
                                                                    [(lam vpp_aflds_322
                                                                    [(lam vpp_cred_323
                                                                    [(lam vpp_cpair_324
                                                                    [(lam vpp_ctag_325
                                                                    [(lam vpp_ispk_334
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_334
                                                                    (delay
                                                                    [(lam vpp_cflds_326
                                                                    [(lam vpp_apkh_327
                                                                    [(lam vpp_match_335
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_335
                                                                    (delay
                                                                    [(lam tl_376
                                                                    [(lam vpp_val_328
                                                                    [(lam vpp_outer_329
                                                                    [(lam vpp_amt_330
                                                                    [(lam vpp_acc1_331
                                                                    [(lam vpp_tail_332
                                                                    [vpp_self_312
                                                                    vpp_tail_332
                                                                    vpp_acc1_331])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_313]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_314
                                                                    vpp_amt_330]])
                                                                    [(lam lookup_fn_362
                                                                    [lookup_fn_362
                                                                    vpp_outer_329])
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
                                                                    (lam lookup_lst_363
                                                                    [(lam lookup_empty_364
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_364
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_365
                                                                    [(lam lookup_key_366
                                                                    [(lam lookup_match_367
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_367
                                                                    (delay
                                                                    [(lam voa_inner_m_343
                                                                    [(lam voa_inner_p_344
                                                                    [(lam lookup_fn_348
                                                                    [lookup_fn_348
                                                                    voa_inner_p_344])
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
                                                                    (lam lookup_lst_349
                                                                    [(lam lookup_empty_350
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_350
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_351
                                                                    [(lam lookup_key_352
                                                                    [(lam lookup_match_353
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_353
                                                                    (delay
                                                                    [(lam voa_amount_d_345
                                                                    [(builtin unIData)
                                                                    voa_amount_d_345])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_351]])
                                                                    (delay
                                                                    [(lam lookup_tail_354
                                                                    [lookup_self
                                                                    lookup_tail_354])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_349]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_352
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
                                                                    POSITION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_351]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_349]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_349]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_343]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_365]])
                                                                    (delay
                                                                    [(lam lookup_tail_368
                                                                    [lookup_self
                                                                    lookup_tail_368])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_363]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_366
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_365]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_363]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_363]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_328]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_376]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_320]])
                                                                    (delay
                                                                    [(lam vpp_tail_332
                                                                    [vpp_self_312
                                                                    vpp_tail_332
                                                                    vpp_acc_314])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_313]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_327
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
                                                                    POSITION_REDEEMER]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_326]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_324]])
                                                                    (delay
                                                                    [(lam vpp_tail_332
                                                                    [vpp_self_312
                                                                    vpp_tail_332
                                                                    vpp_acc_314])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_313]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_325
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_324]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_323]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_322]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_386]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_321]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_320]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_390]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_319]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_313]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_313]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_309]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_397]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_396]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_395]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_401]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])]))
                                                                    [(builtin divideInteger)
                                                                    WS_SEIZE_VALUE
                                                                    WS_PRICE]])
                                                                    [(lam x_294_int_297
                                                                    [(builtin addInteger)
                                                                    x_294_int_297
                                                                    WS_BONUS])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]])
                                                                    [(lam x_282
                                                                    [(builtin divideInteger)
                                                                    x_282
                                                                    (con integer 10000)])
                                                                    [(lam x_286_int_289
                                                                    [(lam y_287_int_290
                                                                    [(builtin multiplyInteger)
                                                                    x_286_int_289
                                                                    y_287_int_290])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    POSITION_REDEEMER]]]]]]]])]))
                                                                    [(lam vpp_policy_b_188
                                                                    [(lam vpp_name_b_189
                                                                    [(lam pair_272
                                                                    [(lam txfields_266
                                                                    [(lam tl_267
                                                                    [(lam tl_268
                                                                    [(lam vpp_outs_d_180
                                                                    [(lam vpp_outs_l_181
                                                                    [(lam vpp_walker_182
                                                                    [vpp_walker_182
                                                                    vpp_outs_l_181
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
                                                                    (lam vpp_self_183
                                                                    (lam vpp_lst_184
                                                                    (lam vpp_acc_185
                                                                    [(lam vpp_empty_204
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_204
                                                                    (delay
                                                                    vpp_acc_185)
                                                                    (delay
                                                                    [(lam vpp_head_190
                                                                    [(lam pair_261
                                                                    [(lam vpp_oflds_191
                                                                    [(lam vpp_addr_192
                                                                    [(lam pair_257
                                                                    [(lam vpp_aflds_193
                                                                    [(lam vpp_cred_194
                                                                    [(lam vpp_cpair_195
                                                                    [(lam vpp_ctag_196
                                                                    [(lam vpp_ispk_205
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_205
                                                                    (delay
                                                                    [(lam vpp_cflds_197
                                                                    [(lam vpp_apkh_198
                                                                    [(lam vpp_match_206
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_206
                                                                    (delay
                                                                    [(lam tl_247
                                                                    [(lam vpp_val_199
                                                                    [(lam vpp_outer_200
                                                                    [(lam vpp_amt_201
                                                                    [(lam vpp_acc1_202
                                                                    [(lam vpp_tail_203
                                                                    [vpp_self_183
                                                                    vpp_tail_203
                                                                    vpp_acc1_202])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_184]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_185
                                                                    vpp_amt_201]])
                                                                    [(lam lookup_fn_233
                                                                    [lookup_fn_233
                                                                    vpp_outer_200])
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
                                                                    (lam lookup_lst_234
                                                                    [(lam lookup_empty_235
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_235
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_236
                                                                    [(lam lookup_key_237
                                                                    [(lam lookup_match_238
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_238
                                                                    (delay
                                                                    [(lam voa_inner_m_214
                                                                    [(lam voa_inner_p_215
                                                                    [(lam lookup_fn_219
                                                                    [lookup_fn_219
                                                                    voa_inner_p_215])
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
                                                                    (lam lookup_lst_220
                                                                    [(lam lookup_empty_221
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_221
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_222
                                                                    [(lam lookup_key_223
                                                                    [(lam lookup_match_224
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_224
                                                                    (delay
                                                                    [(lam voa_amount_d_216
                                                                    [(builtin unIData)
                                                                    voa_amount_d_216])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_222]])
                                                                    (delay
                                                                    [(lam lookup_tail_225
                                                                    [lookup_self
                                                                    lookup_tail_225])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_220]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_223
                                                                    vpp_name_b_189]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_222]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_220]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_220]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_214]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_236]])
                                                                    (delay
                                                                    [(lam lookup_tail_239
                                                                    [lookup_self
                                                                    lookup_tail_239])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_234]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_237
                                                                    vpp_policy_b_188]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_236]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_234]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_234]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_199]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_247]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_191]])
                                                                    (delay
                                                                    [(lam vpp_tail_203
                                                                    [vpp_self_183
                                                                    vpp_tail_203
                                                                    vpp_acc_185])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_184]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_198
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
                                                                    POSITION_DATUM]]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_197]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_195]])
                                                                    (delay
                                                                    [(lam vpp_tail_203
                                                                    [vpp_self_183
                                                                    vpp_tail_203
                                                                    vpp_acc_185])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_184]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_196
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_195]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_194]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_193]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_257]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_192]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_191]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_261]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_190]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_184]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_184]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_180]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_268]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_267]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_266]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_272]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam y_167_int_169
                                                                    [(builtin multiplyInteger)
                                                                    WS_COLLAT_VALUE
                                                                    y_167_int_169])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_ACCRUED
                                                                    (con integer 10000)]])
                                                                    [(lam x_156_int_159
                                                                    [(builtin multiplyInteger)
                                                                    x_156_int_159
                                                                    WS_PRICE])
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
                                                                    POSITION_DATUM]]]]]]]]]])]))]))
                                                                    (delay
                                                                    (error))]))]))]))]))
                                                                    [(lam pair_555
                                                                    [(lam txfields_551
                                                                    [(lam tl_552
                                                                    [(lam rrid_ins_d_480
                                                                    [(lam rrid_ins_l_481
                                                                    [(lam rrid_walker_482
                                                                    [rrid_walker_482
                                                                    rrid_ins_l_481])
                                                                    [(lam f
                                                                    [(lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])
                                                                    (lam x
                                                                    [f
                                                                    (lam v
                                                                    [x x v])])])
                                                                    (lam rrid_self_483
                                                                    (lam rrid_lst_484
                                                                    [(lam rrid_empty_507
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_empty_507
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam rrid_head_486
                                                                    [(lam pair_546
                                                                    [(lam rrid_iflds_487
                                                                    [(lam tl_543
                                                                    [(lam rrid_txout_488
                                                                    [(lam pair_540
                                                                    [(lam rrid_toflds_489
                                                                    [(lam rrid_addr_490
                                                                    [(lam pair_536
                                                                    [(lam rrid_aflds_491
                                                                    [(lam rrid_cred_492
                                                                    [(lam rrid_cpair_493
                                                                    [(lam rrid_ctag_494
                                                                    [(lam rrid_isscr_508
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_isscr_508
                                                                    (delay
                                                                    [(lam rrid_cflds_495
                                                                    [(lam rrid_ahash_496
                                                                    [(lam rrid_hashe_509
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_hashe_509
                                                                    (delay
                                                                    [(lam tl_526
                                                                    [(lam tl_527
                                                                    [(lam rrid_dat_d_497
                                                                    [(lam rrid_dat_p_498
                                                                    [(lam rrid_dat_t_499
                                                                    [(lam rrid_isinl_510
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    rrid_isinl_510
                                                                    (delay
                                                                    [(lam rrid_dat_f_500
                                                                    [(lam rrid_inl_d_501
                                                                    [(lam rrid_inl_p_502
                                                                    [(lam rrid_inl_f_503
                                                                    [(lam rrid_tgt_d_504
                                                                    [(builtin unIData)
                                                                    rrid_tgt_d_504])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_inl_f_503]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_inl_p_502]])
                                                                    [(builtin unConstrData)
                                                                    rrid_inl_d_501]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_dat_f_500]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_dat_p_498]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    rrid_dat_t_499
                                                                    (con integer 2)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rrid_dat_p_498]])
                                                                    [(builtin unConstrData)
                                                                    rrid_dat_d_497]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_527]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_526]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_toflds_489]])
                                                                    (delay
                                                                    [(lam rrid_tail_506
                                                                    [rrid_self_483
                                                                    rrid_tail_506])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_lst_484]])]))
                                                                    [(builtin equalsData)
                                                                    rrid_ahash_496
                                                                    ORACLE_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_cflds_495]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    rrid_cpair_493]])
                                                                    (delay
                                                                    [(lam rrid_tail_506
                                                                    [rrid_self_483
                                                                    rrid_tail_506])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_lst_484]])]))
                                                                    [(builtin equalsInteger)
                                                                    rrid_ctag_494
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    rrid_cpair_493]])
                                                                    [(builtin unConstrData)
                                                                    rrid_cred_492]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_aflds_491]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_536]])
                                                                    [(builtin unConstrData)
                                                                    rrid_addr_490]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_toflds_489]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_540]])
                                                                    [(builtin unConstrData)
                                                                    rrid_txout_488]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_543]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    rrid_iflds_487]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_546]])
                                                                    [(builtin unConstrData)
                                                                    rrid_head_486]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    rrid_lst_484]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    rrid_lst_484]]))]])
                                                                    [(builtin unListData)
                                                                    rrid_ins_d_480]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_552]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_551]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_555]])
                                                                    [(builtin unConstrData)
                                                                    POSITION_CONTEXT]]])
                                                                   [(lam x_475_int_478
                                                                    [(builtin addInteger)
                                                                    x_475_int_478
                                                                    WS_INTEREST])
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
                                                                    POSITION_DATUM]]]]]]]]]]])
                                                                [(lam x_459
                                                                   [(builtin divideInteger)
                                                                    x_459
                                                                    (con integer 315360000000)])
                                                                  [(lam x_463
                                                                    [(builtin multiplyInteger)
                                                                    x_463
                                                                    WS_ELAPSED])
                                                                    [(lam x_467_int_470
                                                                    [(lam y_468_int_471
                                                                    [(builtin multiplyInteger)
                                                                    x_467_int_470
                                                                    y_468_int_471])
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
                                                                    POSITION_DATUM]]]]]]]]]]]])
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
                                                                    POSITION_DATUM]]]]]]]]]]]]])]))
                                                       [(lam y_450_int_452
                                                          [(builtin subtractInteger)
                                                            WS_NOW
                                                            y_450_int_452])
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
                                                                    POSITION_DATUM]]]]]]]]]]]])
                                                    [(lam vf_ctx_pair
                                                       [(lam vf_ctx_fields
                                                          [(lam tl_431
                                                             [(lam tl_432
                                                                [(lam tl_433
                                                                   [(lam tl_434
                                                                    [(lam tl_435
                                                                    [(lam tl_436
                                                                    [(lam tl_437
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
                                                                    tl_437]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_436]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_435]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_434]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_433]])
                                                                  [(force
                                                                    (builtin tailList))
                                                                    tl_432]])
                                                               [(force
                                                                  (builtin tailList))
                                                                 tl_431]])
                                                            [(force
                                                               (builtin tailList))
                                                              vf_ctx_fields]])
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           vf_ctx_pair]])
                                                      [(builtin unConstrData)
                                                        POSITION_CONTEXT]]])
                                                 [(builtin bData)
                                                   (con bytestring #0123456789abcdef0123456789abcdef0123456789abcdef01234567)]])
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe22222222)]])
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