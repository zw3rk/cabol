(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam NAME_CONTEXT
           [(lam v3_ctx_tail1
              [(lam NAME_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam NAME_DATUM
                                            [(lam REGISTRY_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_490
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_490
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             NAME_REDEEMER]]]]]
                                                   (delay
                                                     [(lam time_ctx_pair
                                                        [(lam time_ctx_fields
                                                           [(lam tl_17
                                                              [(lam tl_18
                                                                 [(lam tl_19
                                                                    [(lam tl_20
                                                                    [(lam tl_21
                                                                    [(lam tl_22
                                                                    [(lam tl_23
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_ub_tail
                                                                    [(lam time_ub_data
                                                                    [(lam time_ub_pair
                                                                    [(lam time_ub_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_end
                                                                    [(lam expiry_1_int_2
                                                                    [(lam time_valid_4
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_4
                                                                    (delay
                                                                    [(lam WS_FEE_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_134_int_137
                                                                    [(builtin lessThanInteger)
                                                                    WS_FEE_PAID
                                                                    y_134_int_137])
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
                                                                    NAME_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_EXPIRY
                                                                    [(lam WS_NEW_OWNER_uw_147
                                                                    [(lam WS_NEW_RESOLVED_uw_149
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_550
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
                                                                    [(lam pair_588
                                                                    [(lam txfields_582
                                                                    [(lam tl_583
                                                                    [(lam tl_584
                                                                    [(lam ash_outs_d_552
                                                                    [(lam ash_outs_l_553
                                                                    [(lam ash_out_554
                                                                    [(lam pair_577
                                                                    [(lam ash_out_fields_555
                                                                    [(lam ash_addr_556
                                                                    [(lam ash_addr_pair_557
                                                                    [(lam ash_addr_fields_558
                                                                    [(lam ash_pc_559
                                                                    [(lam ash_pc_pair_560
                                                                    [(lam ash_pc_tag_561
                                                                    [(lam ash_is_script_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_564
                                                                    (delay
                                                                    [(lam ash_pc_fields_562
                                                                    [(lam ash_hash_563
                                                                    [(lam ash_hash_eq_565
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_565
                                                                    (delay
                                                                    [(lam adatum_f_606
                                                                    [(lam adatum_f_607
                                                                    [(lam adatum_f_608
                                                                    [(lam adatum_nil_599
                                                                    [(lam adatum_l_612
                                                                    [(lam adatum_l_613
                                                                    [(lam adatum_l_614
                                                                    [(lam adatum_l_615
                                                                    [(lam adatum_l_616
                                                                    [(lam adatum_l_617
                                                                    [(lam adatum_l_618
                                                                    [(lam adatum_exp_602
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam outputs_d_591
                                                                    [(lam outputs_l_592
                                                                    [(lam txout_593
                                                                    [(lam pair_627
                                                                    [(lam outfields_594
                                                                    [(lam tl_622
                                                                    [(lam tl_623
                                                                    [(lam outdatum_595
                                                                    [(lam dpair_596
                                                                    [(lam dfields_597
                                                                    [(lam adatum_598
                                                                    [(lam eq_603
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_603
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_598
                                                                    adatum_exp_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_597]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_596]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_595]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_623]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_622]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_594]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    txout_593]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_592]])
                                                                    [(builtin unListData)
                                                                    outputs_d_591]])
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
                                                                    NAME_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_618]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]
                                                                    adatum_l_617]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_606
                                                                    adatum_l_616]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_607
                                                                    adatum_l_615]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_608
                                                                    adatum_l_614]])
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
                                                                    NAME_DATUM]]]]]]]
                                                                    adatum_l_613]])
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
                                                                    NAME_DATUM]]]]]]]]
                                                                    adatum_l_612]])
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
                                                                    NAME_DATUM]]]]]]]]]
                                                                    adatum_nil_599]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin bData)
                                                                    WS_NEW_RESOLVED_uw_149]])
                                                                    [(builtin iData)
                                                                    WS_NEW_EXPIRY]])
                                                                    [(builtin bData)
                                                                    WS_NEW_OWNER_uw_147]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_563
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_562]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_560]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_561
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_560]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_559]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_558]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_557]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_577]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_554]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_553]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_552]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_584]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_583]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_582]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_588]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]])]))
                                                                    [(lam pair_543
                                                                    [(lam txfields_537
                                                                    [(lam tl_538
                                                                    [(lam tl_539
                                                                    [(lam cto_outs_d_492
                                                                    [(lam cto_outs_l_493
                                                                    [(lam cto_walker_494
                                                                    [cto_walker_494
                                                                    cto_outs_l_493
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
                                                                    (lam cto_self_495
                                                                    (lam cto_lst_496
                                                                    (lam cto_acc_497
                                                                    [(lam cto_empty_511
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_511
                                                                    (delay
                                                                    cto_acc_497)
                                                                    (delay
                                                                    [(lam cto_head_500
                                                                    [(lam pair_532
                                                                    [(lam cto_toflds_501
                                                                    [(lam cto_addr_502
                                                                    [(lam pair_528
                                                                    [(lam cto_aflds_503
                                                                    [(lam cto_cred_504
                                                                    [(lam cto_cpair_505
                                                                    [(lam cto_ctag_506
                                                                    [(lam cto_isscr_512
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_512
                                                                    (delay
                                                                    [(lam cto_cflds_507
                                                                    [(lam cto_hash_508
                                                                    [(lam cto_hashe_513
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_513
                                                                    (delay
                                                                    [(lam cto_acc1_509
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc1_509])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_497
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_508
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_507]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_505]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_506
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_505]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_504]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_503]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_528]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_501]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_532]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_500]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_496]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_496]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_492]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_539]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_538]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_537]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_543]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]]])
                                                                    [(builtin unBData)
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
                                                                    NAME_DATUM]]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]]]])
                                                                    [(lam x_140_int_143
                                                                    [(lam y_141_int_144
                                                                    [(builtin addInteger)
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]]]]]]]]])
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
                                                                    NAME_DATUM]]]]]]]])]))
                                                                    [(lam vpp_policy_b_46
                                                                    [(lam vpp_name_b_47
                                                                    [(lam pair_130
                                                                    [(lam txfields_124
                                                                    [(lam tl_125
                                                                    [(lam tl_126
                                                                    [(lam vpp_outs_d_38
                                                                    [(lam vpp_outs_l_39
                                                                    [(lam vpp_walker_40
                                                                    [vpp_walker_40
                                                                    vpp_outs_l_39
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
                                                                    (lam vpp_self_41
                                                                    (lam vpp_lst_42
                                                                    (lam vpp_acc_43
                                                                    [(lam vpp_empty_62
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_62
                                                                    (delay
                                                                    vpp_acc_43)
                                                                    (delay
                                                                    [(lam vpp_head_48
                                                                    [(lam pair_119
                                                                    [(lam vpp_oflds_49
                                                                    [(lam vpp_addr_50
                                                                    [(lam pair_115
                                                                    [(lam vpp_aflds_51
                                                                    [(lam vpp_cred_52
                                                                    [(lam vpp_cpair_53
                                                                    [(lam vpp_ctag_54
                                                                    [(lam vpp_ispk_63
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_63
                                                                    (delay
                                                                    [(lam vpp_cflds_55
                                                                    [(lam vpp_apkh_56
                                                                    [(lam vpp_match_64
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_64
                                                                    (delay
                                                                    [(lam tl_105
                                                                    [(lam vpp_val_57
                                                                    [(lam vpp_outer_58
                                                                    [(lam vpp_amt_59
                                                                    [(lam vpp_acc1_60
                                                                    [(lam vpp_tail_61
                                                                    [vpp_self_41
                                                                    vpp_tail_61
                                                                    vpp_acc1_60])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_42]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_43
                                                                    vpp_amt_59]])
                                                                    [(lam lookup_fn_91
                                                                    [lookup_fn_91
                                                                    vpp_outer_58])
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
                                                                    (lam lookup_lst_92
                                                                    [(lam lookup_empty_93
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_93
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_94
                                                                    [(lam lookup_key_95
                                                                    [(lam lookup_match_96
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_96
                                                                    (delay
                                                                    [(lam voa_inner_m_72
                                                                    [(lam voa_inner_p_73
                                                                    [(lam lookup_fn_77
                                                                    [lookup_fn_77
                                                                    voa_inner_p_73])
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
                                                                    (lam lookup_lst_78
                                                                    [(lam lookup_empty_79
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_79
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_80
                                                                    [(lam lookup_key_81
                                                                    [(lam lookup_match_82
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_82
                                                                    (delay
                                                                    [(lam voa_amount_d_74
                                                                    [(builtin unIData)
                                                                    voa_amount_d_74])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_80]])
                                                                    (delay
                                                                    [(lam lookup_tail_83
                                                                    [lookup_self
                                                                    lookup_tail_83])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_78]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_81
                                                                    vpp_name_b_47]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_80]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_78]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_78]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_72]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_94]])
                                                                    (delay
                                                                    [(lam lookup_tail_97
                                                                    [lookup_self
                                                                    lookup_tail_97])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_92]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_95
                                                                    vpp_policy_b_46]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_94]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_92]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_92]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_57]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_105]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_49]])
                                                                    (delay
                                                                    [(lam vpp_tail_61
                                                                    [vpp_self_41
                                                                    vpp_tail_61
                                                                    vpp_acc_43])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_42]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_56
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
                                                                    NAME_DATUM]]]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_55]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_53]])
                                                                    (delay
                                                                    [(lam vpp_tail_61
                                                                    [vpp_self_41
                                                                    vpp_tail_61
                                                                    vpp_acc_43])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_42]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_54
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_53]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_52]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_51]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_115]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_50]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_49]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_119]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_48]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_42]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_42]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_38]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_126]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_125]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_124]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_130]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_1_int_2]])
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
                                                                    NAME_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_23]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_22]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                               time_ctx_fields]])
                                                          [(force
                                                             (force
                                                               (builtin sndPair)))
                                                            time_ctx_pair]])
                                                       [(builtin unConstrData)
                                                         NAME_CONTEXT]])
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_485
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_485
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   NAME_REDEEMER]]]]]
                                                         (delay
                                                           [(lam time_ctx_pair
                                                              [(lam time_ctx_fields
                                                                 [(lam tl_167
                                                                    [(lam tl_168
                                                                    [(lam tl_169
                                                                    [(lam tl_170
                                                                    [(lam tl_171
                                                                    [(lam tl_172
                                                                    [(lam tl_173
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_ub_tail
                                                                    [(lam time_ub_data
                                                                    [(lam time_ub_pair
                                                                    [(lam time_ub_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_end
                                                                    [(lam expiry_151_int_152
                                                                    [(lam time_valid_154
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_154
                                                                    (delay
                                                                    [(lam ignore_223
                                                                    [(lam WS_NEW_EXPIRY_uw_217
                                                                    [(lam WS_NEW_OWNER_uw_219
                                                                    [(lam WS_NEW_RESOLVED_uw_221
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_550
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
                                                                    [(lam pair_588
                                                                    [(lam txfields_582
                                                                    [(lam tl_583
                                                                    [(lam tl_584
                                                                    [(lam ash_outs_d_552
                                                                    [(lam ash_outs_l_553
                                                                    [(lam ash_out_554
                                                                    [(lam pair_577
                                                                    [(lam ash_out_fields_555
                                                                    [(lam ash_addr_556
                                                                    [(lam ash_addr_pair_557
                                                                    [(lam ash_addr_fields_558
                                                                    [(lam ash_pc_559
                                                                    [(lam ash_pc_pair_560
                                                                    [(lam ash_pc_tag_561
                                                                    [(lam ash_is_script_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_564
                                                                    (delay
                                                                    [(lam ash_pc_fields_562
                                                                    [(lam ash_hash_563
                                                                    [(lam ash_hash_eq_565
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_565
                                                                    (delay
                                                                    [(lam adatum_f_606
                                                                    [(lam adatum_f_607
                                                                    [(lam adatum_f_608
                                                                    [(lam adatum_nil_599
                                                                    [(lam adatum_l_612
                                                                    [(lam adatum_l_613
                                                                    [(lam adatum_l_614
                                                                    [(lam adatum_l_615
                                                                    [(lam adatum_l_616
                                                                    [(lam adatum_l_617
                                                                    [(lam adatum_l_618
                                                                    [(lam adatum_exp_602
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam outputs_d_591
                                                                    [(lam outputs_l_592
                                                                    [(lam txout_593
                                                                    [(lam pair_627
                                                                    [(lam outfields_594
                                                                    [(lam tl_622
                                                                    [(lam tl_623
                                                                    [(lam outdatum_595
                                                                    [(lam dpair_596
                                                                    [(lam dfields_597
                                                                    [(lam adatum_598
                                                                    [(lam eq_603
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_603
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_598
                                                                    adatum_exp_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_597]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_596]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_595]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_623]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_622]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_594]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    txout_593]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_592]])
                                                                    [(builtin unListData)
                                                                    outputs_d_591]])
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
                                                                    NAME_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_618]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]
                                                                    adatum_l_617]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_606
                                                                    adatum_l_616]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_607
                                                                    adatum_l_615]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_608
                                                                    adatum_l_614]])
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
                                                                    NAME_DATUM]]]]]]]
                                                                    adatum_l_613]])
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
                                                                    NAME_DATUM]]]]]]]]
                                                                    adatum_l_612]])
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
                                                                    NAME_DATUM]]]]]]]]]
                                                                    adatum_nil_599]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin bData)
                                                                    WS_NEW_RESOLVED_uw_221]])
                                                                    [(builtin iData)
                                                                    WS_NEW_EXPIRY_uw_217]])
                                                                    [(builtin bData)
                                                                    WS_NEW_OWNER_uw_219]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_563
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_562]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_560]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_561
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_560]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_559]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_558]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_557]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_577]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_554]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_553]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_552]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_584]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_583]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_582]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_588]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]])]))
                                                                    [(lam pair_543
                                                                    [(lam txfields_537
                                                                    [(lam tl_538
                                                                    [(lam tl_539
                                                                    [(lam cto_outs_d_492
                                                                    [(lam cto_outs_l_493
                                                                    [(lam cto_walker_494
                                                                    [cto_walker_494
                                                                    cto_outs_l_493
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
                                                                    (lam cto_self_495
                                                                    (lam cto_lst_496
                                                                    (lam cto_acc_497
                                                                    [(lam cto_empty_511
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_511
                                                                    (delay
                                                                    cto_acc_497)
                                                                    (delay
                                                                    [(lam cto_head_500
                                                                    [(lam pair_532
                                                                    [(lam cto_toflds_501
                                                                    [(lam cto_addr_502
                                                                    [(lam pair_528
                                                                    [(lam cto_aflds_503
                                                                    [(lam cto_cred_504
                                                                    [(lam cto_cpair_505
                                                                    [(lam cto_ctag_506
                                                                    [(lam cto_isscr_512
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_512
                                                                    (delay
                                                                    [(lam cto_cflds_507
                                                                    [(lam cto_hash_508
                                                                    [(lam cto_hashe_513
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_513
                                                                    (delay
                                                                    [(lam cto_acc1_509
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc1_509])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_497
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_508
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_507]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_505]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_506
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_505]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_504]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_503]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_528]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_501]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_532]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_500]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_496]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_496]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_492]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_539]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_538]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_537]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_543]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]]])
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
                                                                    NAME_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_REDEEMER]]]]]])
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
                                                                    NAME_DATUM]]]]]]])
                                                                    [(lam pair_214
                                                                    [(lam txfields_196
                                                                    [(lam tl_197
                                                                    [(lam tl_198
                                                                    [(lam tl_199
                                                                    [(lam tl_200
                                                                    [(lam tl_201
                                                                    [(lam tl_202
                                                                    [(lam tl_203
                                                                    [(lam tl_204
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_186
                                                                    [check_sig_186
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]]])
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
                                                                    (lam sigs_184
                                                                    (lam pkh_185
                                                                    [(lam empty_188
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_188
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_190
                                                                    [(lam match_192
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_192
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_194
                                                                    [self
                                                                    rest_194
                                                                    pkh_185])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_184]])]))
                                                                    [(builtin equalsData)
                                                                    sig_190
                                                                    pkh_185]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_184]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_184]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_204]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_203]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_202]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_201]])
                                                                    [(force
                                                                    (builtin tailList))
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
                                                                    txfields_196]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_214]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_151_int_152]])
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
                                                                    NAME_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_173]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_172]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_171]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_170]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_169]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_168]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_167]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  time_ctx_pair]])
                                                             [(builtin unConstrData)
                                                               NAME_CONTEXT]])
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_480
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_480
                                                                    (con integer 2)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_REDEEMER]]]]]
                                                               (delay
                                                                 [(lam time_ctx_pair
                                                                    [(lam time_ctx_fields
                                                                    [(lam tl_240
                                                                    [(lam tl_241
                                                                    [(lam tl_242
                                                                    [(lam tl_243
                                                                    [(lam tl_244
                                                                    [(lam tl_245
                                                                    [(lam tl_246
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_ub_tail
                                                                    [(lam time_ub_data
                                                                    [(lam time_ub_pair
                                                                    [(lam time_ub_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_end
                                                                    [(lam expiry_224_int_225
                                                                    [(lam time_valid_227
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_227
                                                                    (delay
                                                                    [(lam ignore_296
                                                                    [(lam WS_NEW_EXPIRY_uw_290
                                                                    [(lam WS_NEW_OWNER_uw_292
                                                                    [(lam WS_NEW_RESOLVED_uw_294
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_550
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
                                                                    [(lam pair_588
                                                                    [(lam txfields_582
                                                                    [(lam tl_583
                                                                    [(lam tl_584
                                                                    [(lam ash_outs_d_552
                                                                    [(lam ash_outs_l_553
                                                                    [(lam ash_out_554
                                                                    [(lam pair_577
                                                                    [(lam ash_out_fields_555
                                                                    [(lam ash_addr_556
                                                                    [(lam ash_addr_pair_557
                                                                    [(lam ash_addr_fields_558
                                                                    [(lam ash_pc_559
                                                                    [(lam ash_pc_pair_560
                                                                    [(lam ash_pc_tag_561
                                                                    [(lam ash_is_script_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_564
                                                                    (delay
                                                                    [(lam ash_pc_fields_562
                                                                    [(lam ash_hash_563
                                                                    [(lam ash_hash_eq_565
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_565
                                                                    (delay
                                                                    [(lam adatum_f_606
                                                                    [(lam adatum_f_607
                                                                    [(lam adatum_f_608
                                                                    [(lam adatum_nil_599
                                                                    [(lam adatum_l_612
                                                                    [(lam adatum_l_613
                                                                    [(lam adatum_l_614
                                                                    [(lam adatum_l_615
                                                                    [(lam adatum_l_616
                                                                    [(lam adatum_l_617
                                                                    [(lam adatum_l_618
                                                                    [(lam adatum_exp_602
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam outputs_d_591
                                                                    [(lam outputs_l_592
                                                                    [(lam txout_593
                                                                    [(lam pair_627
                                                                    [(lam outfields_594
                                                                    [(lam tl_622
                                                                    [(lam tl_623
                                                                    [(lam outdatum_595
                                                                    [(lam dpair_596
                                                                    [(lam dfields_597
                                                                    [(lam adatum_598
                                                                    [(lam eq_603
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_603
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_598
                                                                    adatum_exp_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_597]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_596]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_595]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_623]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_622]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_594]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    txout_593]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_592]])
                                                                    [(builtin unListData)
                                                                    outputs_d_591]])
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
                                                                    NAME_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_618]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]
                                                                    adatum_l_617]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_606
                                                                    adatum_l_616]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_607
                                                                    adatum_l_615]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_608
                                                                    adatum_l_614]])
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
                                                                    NAME_DATUM]]]]]]]
                                                                    adatum_l_613]])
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
                                                                    NAME_DATUM]]]]]]]]
                                                                    adatum_l_612]])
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
                                                                    NAME_DATUM]]]]]]]]]
                                                                    adatum_nil_599]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin bData)
                                                                    WS_NEW_RESOLVED_uw_294]])
                                                                    [(builtin iData)
                                                                    WS_NEW_EXPIRY_uw_290]])
                                                                    [(builtin bData)
                                                                    WS_NEW_OWNER_uw_292]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_563
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_562]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_560]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_561
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_560]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_559]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_558]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_557]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_577]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_554]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_553]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_552]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_584]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_583]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_582]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_588]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]])]))
                                                                    [(lam pair_543
                                                                    [(lam txfields_537
                                                                    [(lam tl_538
                                                                    [(lam tl_539
                                                                    [(lam cto_outs_d_492
                                                                    [(lam cto_outs_l_493
                                                                    [(lam cto_walker_494
                                                                    [cto_walker_494
                                                                    cto_outs_l_493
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
                                                                    (lam cto_self_495
                                                                    (lam cto_lst_496
                                                                    (lam cto_acc_497
                                                                    [(lam cto_empty_511
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_511
                                                                    (delay
                                                                    cto_acc_497)
                                                                    (delay
                                                                    [(lam cto_head_500
                                                                    [(lam pair_532
                                                                    [(lam cto_toflds_501
                                                                    [(lam cto_addr_502
                                                                    [(lam pair_528
                                                                    [(lam cto_aflds_503
                                                                    [(lam cto_cred_504
                                                                    [(lam cto_cpair_505
                                                                    [(lam cto_ctag_506
                                                                    [(lam cto_isscr_512
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_512
                                                                    (delay
                                                                    [(lam cto_cflds_507
                                                                    [(lam cto_hash_508
                                                                    [(lam cto_hashe_513
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_513
                                                                    (delay
                                                                    [(lam cto_acc1_509
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc1_509])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_497
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_508
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_507]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_505]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_506
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_505]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_504]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_503]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_528]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_501]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_532]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_500]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_496]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_496]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_492]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_539]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_538]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_537]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_543]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]]])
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
                                                                    NAME_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]]]])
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
                                                                    NAME_DATUM]]]]]]])
                                                                    [(lam pair_287
                                                                    [(lam txfields_269
                                                                    [(lam tl_270
                                                                    [(lam tl_271
                                                                    [(lam tl_272
                                                                    [(lam tl_273
                                                                    [(lam tl_274
                                                                    [(lam tl_275
                                                                    [(lam tl_276
                                                                    [(lam tl_277
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_259
                                                                    [check_sig_259
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]]])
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
                                                                    (lam sigs_257
                                                                    (lam pkh_258
                                                                    [(lam empty_261
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_261
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_263
                                                                    [(lam match_265
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_265
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_267
                                                                    [self
                                                                    rest_267
                                                                    pkh_258])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_257]])]))
                                                                    [(builtin equalsData)
                                                                    sig_263
                                                                    pkh_258]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_257]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_257]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_277]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_276]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_275]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_274]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_273]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_272]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_271]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_270]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_269]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_287]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end
                                                                    expiry_224_int_225]])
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
                                                                    NAME_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ub_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ub_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ub_tail]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_246]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_245]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_244]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_243]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_242]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_241]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_240]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                   [(builtin unConstrData)
                                                                    NAME_CONTEXT]])
                                                               (delay
                                                                 (force
                                                                   [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam cc_unwrapped_475
                                                                    [(builtin equalsInteger)
                                                                    cc_unwrapped_475
                                                                    (con integer 3)])
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_REDEEMER]]]]]
                                                                    (delay
                                                                    [(lam time_ctx_pair
                                                                    [(lam time_ctx_fields
                                                                    [(lam tl_312
                                                                    [(lam tl_313
                                                                    [(lam tl_314
                                                                    [(lam tl_315
                                                                    [(lam tl_316
                                                                    [(lam tl_317
                                                                    [(lam tl_318
                                                                    [(lam time_vr_data
                                                                    [(lam time_vr_pair
                                                                    [(lam time_vr_fields
                                                                    [(lam time_lb_data
                                                                    [(lam time_lb_pair
                                                                    [(lam time_lb_fields
                                                                    [(lam time_ext_data
                                                                    [(lam time_ext_pair
                                                                    [(lam time_ext_fields
                                                                    [(lam time_val_data
                                                                    [(lam time_range_start
                                                                    [(lam deadline_297_int_298
                                                                    [(lam time_valid_300
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_300
                                                                    (delay
                                                                    [(lam WS_FEE_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_429_int_432
                                                                    [(builtin lessThanInteger)
                                                                    WS_FEE_PAID
                                                                    y_429_int_432])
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
                                                                    NAME_DATUM]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NOW
                                                                    [(lam WS_NEW_EXPIRY
                                                                    [(lam WS_NEW_OWNER_uw_468
                                                                    [(lam WS_NEW_RESOLVED_uw_470
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_550
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_550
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
                                                                    [(lam pair_588
                                                                    [(lam txfields_582
                                                                    [(lam tl_583
                                                                    [(lam tl_584
                                                                    [(lam ash_outs_d_552
                                                                    [(lam ash_outs_l_553
                                                                    [(lam ash_out_554
                                                                    [(lam pair_577
                                                                    [(lam ash_out_fields_555
                                                                    [(lam ash_addr_556
                                                                    [(lam ash_addr_pair_557
                                                                    [(lam ash_addr_fields_558
                                                                    [(lam ash_pc_559
                                                                    [(lam ash_pc_pair_560
                                                                    [(lam ash_pc_tag_561
                                                                    [(lam ash_is_script_564
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_564
                                                                    (delay
                                                                    [(lam ash_pc_fields_562
                                                                    [(lam ash_hash_563
                                                                    [(lam ash_hash_eq_565
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_565
                                                                    (delay
                                                                    [(lam adatum_f_606
                                                                    [(lam adatum_f_607
                                                                    [(lam adatum_f_608
                                                                    [(lam adatum_nil_599
                                                                    [(lam adatum_l_612
                                                                    [(lam adatum_l_613
                                                                    [(lam adatum_l_614
                                                                    [(lam adatum_l_615
                                                                    [(lam adatum_l_616
                                                                    [(lam adatum_l_617
                                                                    [(lam adatum_l_618
                                                                    [(lam adatum_exp_602
                                                                    [(lam pair_638
                                                                    [(lam txfields_632
                                                                    [(lam tl_633
                                                                    [(lam tl_634
                                                                    [(lam outputs_d_591
                                                                    [(lam outputs_l_592
                                                                    [(lam txout_593
                                                                    [(lam pair_627
                                                                    [(lam outfields_594
                                                                    [(lam tl_622
                                                                    [(lam tl_623
                                                                    [(lam outdatum_595
                                                                    [(lam dpair_596
                                                                    [(lam dfields_597
                                                                    [(lam adatum_598
                                                                    [(lam eq_603
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_603
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_598
                                                                    adatum_exp_602]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_597]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_596]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_595]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_623]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_622]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_594]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_627]])
                                                                    [(builtin unConstrData)
                                                                    txout_593]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_592]])
                                                                    [(builtin unListData)
                                                                    outputs_d_591]])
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
                                                                    NAME_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_618]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_DATUM]]]
                                                                    adatum_l_617]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_606
                                                                    adatum_l_616]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_607
                                                                    adatum_l_615]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    adatum_f_608
                                                                    adatum_l_614]])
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
                                                                    NAME_DATUM]]]]]]]
                                                                    adatum_l_613]])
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
                                                                    NAME_DATUM]]]]]]]]
                                                                    adatum_l_612]])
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
                                                                    NAME_DATUM]]]]]]]]]
                                                                    adatum_nil_599]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    [(builtin bData)
                                                                    WS_NEW_RESOLVED_uw_470]])
                                                                    [(builtin iData)
                                                                    WS_NEW_EXPIRY]])
                                                                    [(builtin bData)
                                                                    WS_NEW_OWNER_uw_468]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_563
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_562]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_560]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_561
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_560]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_559]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_558]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_557]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_556]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_555]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_577]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_554]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_553]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_552]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_584]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_583]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_582]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_588]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]])]))
                                                                    [(lam pair_543
                                                                    [(lam txfields_537
                                                                    [(lam tl_538
                                                                    [(lam tl_539
                                                                    [(lam cto_outs_d_492
                                                                    [(lam cto_outs_l_493
                                                                    [(lam cto_walker_494
                                                                    [cto_walker_494
                                                                    cto_outs_l_493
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
                                                                    (lam cto_self_495
                                                                    (lam cto_lst_496
                                                                    (lam cto_acc_497
                                                                    [(lam cto_empty_511
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_511
                                                                    (delay
                                                                    cto_acc_497)
                                                                    (delay
                                                                    [(lam cto_head_500
                                                                    [(lam pair_532
                                                                    [(lam cto_toflds_501
                                                                    [(lam cto_addr_502
                                                                    [(lam pair_528
                                                                    [(lam cto_aflds_503
                                                                    [(lam cto_cred_504
                                                                    [(lam cto_cpair_505
                                                                    [(lam cto_ctag_506
                                                                    [(lam cto_isscr_512
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_512
                                                                    (delay
                                                                    [(lam cto_cflds_507
                                                                    [(lam cto_hash_508
                                                                    [(lam cto_hashe_513
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_513
                                                                    (delay
                                                                    [(lam cto_acc1_509
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc1_509])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_497
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_508
                                                                    REGISTRY_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_507]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_505]])
                                                                    (delay
                                                                    [(lam cto_tail_510
                                                                    [cto_self_495
                                                                    cto_tail_510
                                                                    cto_acc_497])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_496]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_506
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_505]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_504]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_503]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_528]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_502]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_501]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_532]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_500]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_496]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_496]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_492]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_539]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_538]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_537]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_543]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]]])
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
                                                                    NAME_REDEEMER]]]]]]])
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    NAME_REDEEMER]]]]]])
                                                                    [(lam y_464_int_466
                                                                    [(builtin addInteger)
                                                                    WS_NOW
                                                                    y_464_int_466])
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
                                                                    NAME_DATUM]]]]]]]]]]]])
                                                                    [(lam vf_ctx_pair
                                                                    [(lam vf_ctx_fields
                                                                    [(lam tl_445
                                                                    [(lam tl_446
                                                                    [(lam tl_447
                                                                    [(lam tl_448
                                                                    [(lam tl_449
                                                                    [(lam tl_450
                                                                    [(lam tl_451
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
                                                                    tl_451]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_450]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_449]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_448]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_447]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_446]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_445]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vf_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vf_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]]])]))
                                                                    [(lam vpp_policy_b_341
                                                                    [(lam vpp_name_b_342
                                                                    [(lam pair_425
                                                                    [(lam txfields_419
                                                                    [(lam tl_420
                                                                    [(lam tl_421
                                                                    [(lam vpp_outs_d_333
                                                                    [(lam vpp_outs_l_334
                                                                    [(lam vpp_walker_335
                                                                    [vpp_walker_335
                                                                    vpp_outs_l_334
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
                                                                    (lam vpp_self_336
                                                                    (lam vpp_lst_337
                                                                    (lam vpp_acc_338
                                                                    [(lam vpp_empty_357
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_357
                                                                    (delay
                                                                    vpp_acc_338)
                                                                    (delay
                                                                    [(lam vpp_head_343
                                                                    [(lam pair_414
                                                                    [(lam vpp_oflds_344
                                                                    [(lam vpp_addr_345
                                                                    [(lam pair_410
                                                                    [(lam vpp_aflds_346
                                                                    [(lam vpp_cred_347
                                                                    [(lam vpp_cpair_348
                                                                    [(lam vpp_ctag_349
                                                                    [(lam vpp_ispk_358
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_358
                                                                    (delay
                                                                    [(lam vpp_cflds_350
                                                                    [(lam vpp_apkh_351
                                                                    [(lam vpp_match_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_359
                                                                    (delay
                                                                    [(lam tl_400
                                                                    [(lam vpp_val_352
                                                                    [(lam vpp_outer_353
                                                                    [(lam vpp_amt_354
                                                                    [(lam vpp_acc1_355
                                                                    [(lam vpp_tail_356
                                                                    [vpp_self_336
                                                                    vpp_tail_356
                                                                    vpp_acc1_355])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_337]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_338
                                                                    vpp_amt_354]])
                                                                    [(lam lookup_fn_386
                                                                    [lookup_fn_386
                                                                    vpp_outer_353])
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
                                                                    (lam lookup_lst_387
                                                                    [(lam lookup_empty_388
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_388
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_389
                                                                    [(lam lookup_key_390
                                                                    [(lam lookup_match_391
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_391
                                                                    (delay
                                                                    [(lam voa_inner_m_367
                                                                    [(lam voa_inner_p_368
                                                                    [(lam lookup_fn_372
                                                                    [lookup_fn_372
                                                                    voa_inner_p_368])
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
                                                                    (lam lookup_lst_373
                                                                    [(lam lookup_empty_374
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_374
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_375
                                                                    [(lam lookup_key_376
                                                                    [(lam lookup_match_377
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_377
                                                                    (delay
                                                                    [(lam voa_amount_d_369
                                                                    [(builtin unIData)
                                                                    voa_amount_d_369])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_375]])
                                                                    (delay
                                                                    [(lam lookup_tail_378
                                                                    [lookup_self
                                                                    lookup_tail_378])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_373]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_376
                                                                    vpp_name_b_342]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_375]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_373]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_373]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_367]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_389]])
                                                                    (delay
                                                                    [(lam lookup_tail_392
                                                                    [lookup_self
                                                                    lookup_tail_392])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_387]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_390
                                                                    vpp_policy_b_341]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_389]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_387]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_387]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_352]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_400]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_344]])
                                                                    (delay
                                                                    [(lam vpp_tail_356
                                                                    [vpp_self_336
                                                                    vpp_tail_356
                                                                    vpp_acc_338])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_337]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_351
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
                                                                    NAME_DATUM]]]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_350]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_348]])
                                                                    (delay
                                                                    [(lam vpp_tail_356
                                                                    [vpp_self_336
                                                                    vpp_tail_356
                                                                    vpp_acc_338])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_337]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_349
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_348]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_347]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_346]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_345]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_344]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_414]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_343]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_337]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_337]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_333]])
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
                                                                    NAME_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_297_int_298
                                                                    time_range_start]])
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
                                                                    NAME_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    time_val_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_ext_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ext_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_ext_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_lb_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_lb_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_lb_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    time_vr_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_vr_pair]])
                                                                    [(builtin unConstrData)
                                                                    time_vr_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_318]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_317]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_316]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_315]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_314]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_313]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_312]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                    [(builtin unConstrData)
                                                                    NAME_CONTEXT]])
                                                                    (delay
                                                                    (error))]))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababcafe11111111)]])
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