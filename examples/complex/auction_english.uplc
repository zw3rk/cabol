(program 1.1.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam AUCTION_CONTEXT
           [(lam v3_ctx_tail1
              [(lam AUCTION_REDEEMER
                 [(lam v3_ctx_tail2
                    [(lam v3_scriptInfo
                       [(lam v3_si_pair
                          [(lam v3_si_fields
                             [(lam v3_si_tail
                                [(lam v3_maybeDatum
                                   [(lam v3_md_pair
                                      [(lam v3_md_fields
                                         [(lam AUCTION_DATUM
                                            [(lam AUCTION_SCRIPT
                                               (force
                                                 [(force (builtin ifThenElse))
                                                   [(lam cc_unwrapped_964
                                                      [(builtin equalsInteger)
                                                        cc_unwrapped_964
                                                        (con integer 0)])
                                                     [(builtin unIData)
                                                       [(force
                                                          (builtin headList))
                                                         [(force
                                                            (force
                                                              (builtin sndPair)))
                                                           [(builtin unConstrData)
                                                             AUCTION_REDEEMER]]]]]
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
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_34_int_38
                                                                    [(lam y_35_int_39
                                                                    [(builtin lessThanInteger)
                                                                    x_34_int_38
                                                                    y_35_int_39])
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
                                                                    AUCTION_DATUM]]]]]]]]])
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
                                                                    AUCTION_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_42_int_46
                                                                    [(lam y_43_int_47
                                                                    [(lam gt_result_48
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    gt_result_48
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin lessThanInteger)
                                                                    y_43_int_47
                                                                    x_42_int_46]])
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
                                                                    AUCTION_DATUM]]]]]]]]]]]])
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
                                                                    AUCTION_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_OUT_COUNT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam eq_result_109
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_109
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
                                                                    [(lam pair_147
                                                                    [(lam txfields_141
                                                                    [(lam tl_142
                                                                    [(lam tl_143
                                                                    [(lam ash_outs_d_111
                                                                    [(lam ash_outs_l_112
                                                                    [(lam ash_out_113
                                                                    [(lam pair_136
                                                                    [(lam ash_out_fields_114
                                                                    [(lam ash_addr_115
                                                                    [(lam ash_addr_pair_116
                                                                    [(lam ash_addr_fields_117
                                                                    [(lam ash_pc_118
                                                                    [(lam ash_pc_pair_119
                                                                    [(lam ash_pc_tag_120
                                                                    [(lam ash_is_script_123
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_is_script_123
                                                                    (delay
                                                                    [(lam ash_pc_fields_121
                                                                    [(lam ash_hash_122
                                                                    [(lam ash_hash_eq_124
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_124
                                                                    (delay
                                                                    [(lam adatum_nil_158
                                                                    [(lam adatum_l_172
                                                                    [(lam adatum_l_173
                                                                    [(lam adatum_l_174
                                                                    [(lam adatum_l_175
                                                                    [(lam adatum_l_176
                                                                    [(lam adatum_l_177
                                                                    [(lam adatum_l_178
                                                                    [(lam adatum_l_179
                                                                    [(lam adatum_exp_161
                                                                    [(lam pair_199
                                                                    [(lam txfields_193
                                                                    [(lam tl_194
                                                                    [(lam tl_195
                                                                    [(lam outputs_d_150
                                                                    [(lam outputs_l_151
                                                                    [(lam txout_152
                                                                    [(lam pair_188
                                                                    [(lam outfields_153
                                                                    [(lam tl_183
                                                                    [(lam tl_184
                                                                    [(lam outdatum_154
                                                                    [(lam dpair_155
                                                                    [(lam dfields_156
                                                                    [(lam adatum_157
                                                                    [(lam eq_162
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_162
                                                                    (delay
                                                                    [(lam WS_ASSET_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_308_int_311
                                                                    [(lam eq_result_312
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_312
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_ASSET_AT_OUT
                                                                    y_308_int_311]])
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
                                                                    AUCTION_DATUM]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOV_AT_OUT
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_414_int_417
                                                                    [(lam eq_result_418
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_418
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    WS_LOV_AT_OUT
                                                                    y_414_int_417]])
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
                                                                    AUCTION_REDEEMER]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_420_int_424
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    x_420_int_424])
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
                                                                    AUCTION_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    [(lam WS_REFUND_PAID
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_526_int_529
                                                                    [(builtin lessThanInteger)
                                                                    WS_REFUND_PAID
                                                                    y_526_int_529])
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
                                                                    AUCTION_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_438
                                                                    [(lam vpp_name_b_439
                                                                    [(lam pair_522
                                                                    [(lam txfields_516
                                                                    [(lam tl_517
                                                                    [(lam tl_518
                                                                    [(lam vpp_outs_d_430
                                                                    [(lam vpp_outs_l_431
                                                                    [(lam vpp_walker_432
                                                                    [vpp_walker_432
                                                                    vpp_outs_l_431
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
                                                                    (lam vpp_self_433
                                                                    (lam vpp_lst_434
                                                                    (lam vpp_acc_435
                                                                    [(lam vpp_empty_454
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_454
                                                                    (delay
                                                                    vpp_acc_435)
                                                                    (delay
                                                                    [(lam vpp_head_440
                                                                    [(lam pair_511
                                                                    [(lam vpp_oflds_441
                                                                    [(lam vpp_addr_442
                                                                    [(lam pair_507
                                                                    [(lam vpp_aflds_443
                                                                    [(lam vpp_cred_444
                                                                    [(lam vpp_cpair_445
                                                                    [(lam vpp_ctag_446
                                                                    [(lam vpp_ispk_455
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_455
                                                                    (delay
                                                                    [(lam vpp_cflds_447
                                                                    [(lam vpp_apkh_448
                                                                    [(lam vpp_match_456
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_456
                                                                    (delay
                                                                    [(lam tl_497
                                                                    [(lam vpp_val_449
                                                                    [(lam vpp_outer_450
                                                                    [(lam vpp_amt_451
                                                                    [(lam vpp_acc1_452
                                                                    [(lam vpp_tail_453
                                                                    [vpp_self_433
                                                                    vpp_tail_453
                                                                    vpp_acc1_452])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_434]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_435
                                                                    vpp_amt_451]])
                                                                    [(lam lookup_fn_483
                                                                    [lookup_fn_483
                                                                    vpp_outer_450])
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
                                                                    (lam lookup_lst_484
                                                                    [(lam lookup_empty_485
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_485
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_486
                                                                    [(lam lookup_key_487
                                                                    [(lam lookup_match_488
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_488
                                                                    (delay
                                                                    [(lam voa_inner_m_464
                                                                    [(lam voa_inner_p_465
                                                                    [(lam lookup_fn_469
                                                                    [lookup_fn_469
                                                                    voa_inner_p_465])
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
                                                                    (lam lookup_lst_470
                                                                    [(lam lookup_empty_471
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_471
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_472
                                                                    [(lam lookup_key_473
                                                                    [(lam lookup_match_474
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_474
                                                                    (delay
                                                                    [(lam voa_amount_d_466
                                                                    [(builtin unIData)
                                                                    voa_amount_d_466])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_472]])
                                                                    (delay
                                                                    [(lam lookup_tail_475
                                                                    [lookup_self
                                                                    lookup_tail_475])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_470]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_473
                                                                    vpp_name_b_439]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_472]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_470]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_470]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_464]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_486]])
                                                                    (delay
                                                                    [(lam lookup_tail_489
                                                                    [lookup_self
                                                                    lookup_tail_489])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_484]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_487
                                                                    vpp_policy_b_438]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_486]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_484]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_484]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_449]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_497]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_441]])
                                                                    (delay
                                                                    [(lam vpp_tail_453
                                                                    [vpp_self_433
                                                                    vpp_tail_453
                                                                    vpp_acc_435])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_434]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_448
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
                                                                    AUCTION_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_447]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_445]])
                                                                    (delay
                                                                    [(lam vpp_tail_453
                                                                    [vpp_self_433
                                                                    vpp_tail_453
                                                                    vpp_acc_435])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_434]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_446
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_445]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_444]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_443]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_507]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_442]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_441]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_511]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_440]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_434]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_434]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_430]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_518]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_517]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_516]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_522]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])
                                                                    (delay
                                                                    (con unit ()))]))]))
                                                                    [(lam sov_policy_b_326
                                                                    [(lam sov_name_b_327
                                                                    [(lam pair_410
                                                                    [(lam txfields_404
                                                                    [(lam tl_405
                                                                    [(lam tl_406
                                                                    [(lam sov_outs_d_318
                                                                    [(lam sov_outs_l_319
                                                                    [(lam sov_walker_320
                                                                    [sov_walker_320
                                                                    sov_outs_l_319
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
                                                                    (lam sov_self_321
                                                                    (lam sov_lst_322
                                                                    (lam sov_acc_323
                                                                    [(lam sov_empty_342
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_342
                                                                    (delay
                                                                    sov_acc_323)
                                                                    (delay
                                                                    [(lam sov_head_328
                                                                    [(lam pair_399
                                                                    [(lam sov_toflds_329
                                                                    [(lam sov_addr_330
                                                                    [(lam pair_395
                                                                    [(lam sov_aflds_331
                                                                    [(lam sov_cred_332
                                                                    [(lam sov_cpair_333
                                                                    [(lam sov_ctag_334
                                                                    [(lam sov_isscr_343
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_343
                                                                    (delay
                                                                    [(lam sov_cflds_335
                                                                    [(lam sov_ahash_336
                                                                    [(lam sov_hashe_344
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_344
                                                                    (delay
                                                                    [(lam tl_385
                                                                    [(lam sov_val_337
                                                                    [(lam sov_outer_338
                                                                    [(lam sov_amt_339
                                                                    [(lam sov_acc1_340
                                                                    [(lam sov_tail_341
                                                                    [sov_self_321
                                                                    sov_tail_341
                                                                    sov_acc1_340])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_322]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_323
                                                                    sov_amt_339]])
                                                                    [(lam lookup_fn_371
                                                                    [lookup_fn_371
                                                                    sov_outer_338])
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
                                                                    (lam lookup_lst_372
                                                                    [(lam lookup_empty_373
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_373
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_374
                                                                    [(lam lookup_key_375
                                                                    [(lam lookup_match_376
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_376
                                                                    (delay
                                                                    [(lam voa_inner_m_352
                                                                    [(lam voa_inner_p_353
                                                                    [(lam lookup_fn_357
                                                                    [lookup_fn_357
                                                                    voa_inner_p_353])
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
                                                                    (lam lookup_lst_358
                                                                    [(lam lookup_empty_359
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_359
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_360
                                                                    [(lam lookup_key_361
                                                                    [(lam lookup_match_362
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_362
                                                                    (delay
                                                                    [(lam voa_amount_d_354
                                                                    [(builtin unIData)
                                                                    voa_amount_d_354])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_360]])
                                                                    (delay
                                                                    [(lam lookup_tail_363
                                                                    [lookup_self
                                                                    lookup_tail_363])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_358]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_361
                                                                    sov_name_b_327]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_360]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_358]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_358]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_352]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_374]])
                                                                    (delay
                                                                    [(lam lookup_tail_377
                                                                    [lookup_self
                                                                    lookup_tail_377])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_372]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_375
                                                                    sov_policy_b_326]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_374]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_372]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_372]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_337]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_385]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_329]])
                                                                    (delay
                                                                    [(lam sov_tail_341
                                                                    [sov_self_321
                                                                    sov_tail_341
                                                                    sov_acc_323])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_322]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_336
                                                                    AUCTION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_335]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_333]])
                                                                    (delay
                                                                    [(lam sov_tail_341
                                                                    [sov_self_321
                                                                    sov_tail_341
                                                                    sov_acc_323])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_322]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_334
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_333]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_332]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_331]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_395]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_330]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_329]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_399]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_328]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_322]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_322]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_318]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_406]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_405]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_404]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_410]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam pair_304
                                                                    [(lam txfields_298
                                                                    [(lam tl_299
                                                                    [(lam tl_300
                                                                    [(lam sov_outs_d_212
                                                                    [(lam sov_outs_l_213
                                                                    [(lam sov_walker_214
                                                                    [sov_walker_214
                                                                    sov_outs_l_213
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
                                                                    (lam sov_self_215
                                                                    (lam sov_lst_216
                                                                    (lam sov_acc_217
                                                                    [(lam sov_empty_236
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_empty_236
                                                                    (delay
                                                                    sov_acc_217)
                                                                    (delay
                                                                    [(lam sov_head_222
                                                                    [(lam pair_293
                                                                    [(lam sov_toflds_223
                                                                    [(lam sov_addr_224
                                                                    [(lam pair_289
                                                                    [(lam sov_aflds_225
                                                                    [(lam sov_cred_226
                                                                    [(lam sov_cpair_227
                                                                    [(lam sov_ctag_228
                                                                    [(lam sov_isscr_237
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_isscr_237
                                                                    (delay
                                                                    [(lam sov_cflds_229
                                                                    [(lam sov_ahash_230
                                                                    [(lam sov_hashe_238
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    sov_hashe_238
                                                                    (delay
                                                                    [(lam tl_279
                                                                    [(lam sov_val_231
                                                                    [(lam sov_outer_232
                                                                    [(lam sov_amt_233
                                                                    [(lam sov_acc1_234
                                                                    [(lam sov_tail_235
                                                                    [sov_self_215
                                                                    sov_tail_235
                                                                    sov_acc1_234])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_216]])
                                                                    [(builtin addInteger)
                                                                    sov_acc_217
                                                                    sov_amt_233]])
                                                                    [(lam lookup_fn_265
                                                                    [lookup_fn_265
                                                                    sov_outer_232])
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
                                                                    (lam lookup_lst_266
                                                                    [(lam lookup_empty_267
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_267
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_268
                                                                    [(lam lookup_key_269
                                                                    [(lam lookup_match_270
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_270
                                                                    (delay
                                                                    [(lam voa_inner_m_246
                                                                    [(lam voa_inner_p_247
                                                                    [(lam lookup_fn_251
                                                                    [lookup_fn_251
                                                                    voa_inner_p_247])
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
                                                                    (lam lookup_lst_252
                                                                    [(lam lookup_empty_253
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_253
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_254
                                                                    [(lam lookup_key_255
                                                                    [(lam lookup_match_256
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_256
                                                                    (delay
                                                                    [(lam voa_amount_d_248
                                                                    [(builtin unIData)
                                                                    voa_amount_d_248])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_254]])
                                                                    (delay
                                                                    [(lam lookup_tail_257
                                                                    [lookup_self
                                                                    lookup_tail_257])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_252]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_255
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
                                                                    AUCTION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_254]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_252]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_252]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_246]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_268]])
                                                                    (delay
                                                                    [(lam lookup_tail_271
                                                                    [lookup_self
                                                                    lookup_tail_271])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_266]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_269
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_268]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_266]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_266]]))]]])
                                                                    [(builtin unMapData)
                                                                    sov_val_231]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_279]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_toflds_223]])
                                                                    (delay
                                                                    [(lam sov_tail_235
                                                                    [sov_self_215
                                                                    sov_tail_235
                                                                    sov_acc_217])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_216]])]))
                                                                    [(builtin equalsData)
                                                                    sov_ahash_230
                                                                    AUCTION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_cflds_229]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    sov_cpair_227]])
                                                                    (delay
                                                                    [(lam sov_tail_235
                                                                    [sov_self_215
                                                                    sov_tail_235
                                                                    sov_acc_217])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sov_lst_216]])]))
                                                                    [(builtin equalsInteger)
                                                                    sov_ctag_228
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    sov_cpair_227]])
                                                                    [(builtin unConstrData)
                                                                    sov_cred_226]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_aflds_225]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_289]])
                                                                    [(builtin unConstrData)
                                                                    sov_addr_224]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_toflds_223]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_293]])
                                                                    [(builtin unConstrData)
                                                                    sov_head_222]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sov_lst_216]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sov_lst_216]])))]])
                                                                    [(builtin unListData)
                                                                    sov_outs_d_212]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_300]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_299]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_298]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_304]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    adatum_157
                                                                    adatum_exp_161]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    dfields_156]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    dpair_155]])
                                                                    [(builtin unConstrData)
                                                                    outdatum_154]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_184]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_183]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    outfields_153]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_188]])
                                                                    [(builtin unConstrData)
                                                                    txout_152]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    outputs_l_151]])
                                                                    [(builtin unListData)
                                                                    outputs_d_150]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_195]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_194]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_193]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_199]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]])
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    adatum_l_179]])
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]
                                                                    adatum_l_178]])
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
                                                                    AUCTION_DATUM]]]]
                                                                    adatum_l_177]])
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
                                                                    AUCTION_DATUM]]]]]
                                                                    adatum_l_176]])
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
                                                                    AUCTION_DATUM]]]]]]
                                                                    adatum_l_175]])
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
                                                                    AUCTION_DATUM]]]]]]]
                                                                    adatum_l_174]])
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
                                                                    AUCTION_DATUM]]]]]]]]
                                                                    adatum_l_173]])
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
                                                                    AUCTION_REDEEMER]]]]
                                                                    adatum_l_172]])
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
                                                                    AUCTION_REDEEMER]]]]]
                                                                    adatum_nil_158]])
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_122
                                                                    AUCTION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_121]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_119]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    ash_pc_tag_120
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    ash_pc_pair_119]])
                                                                    [(builtin unConstrData)
                                                                    ash_pc_118]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_addr_fields_117]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_addr_pair_116]])
                                                                    [(builtin unConstrData)
                                                                    ash_addr_115]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_out_fields_114]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_136]])
                                                                    [(builtin unConstrData)
                                                                    ash_out_113]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_outs_l_112]])
                                                                    [(builtin unListData)
                                                                    ash_outs_d_111]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_143]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_142]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_141]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_147]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]])]))
                                                                    [(lam pair_102
                                                                    [(lam txfields_96
                                                                    [(lam tl_97
                                                                    [(lam tl_98
                                                                    [(lam cto_outs_d_51
                                                                    [(lam cto_outs_l_52
                                                                    [(lam cto_walker_53
                                                                    [cto_walker_53
                                                                    cto_outs_l_52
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
                                                                    (lam cto_self_54
                                                                    (lam cto_lst_55
                                                                    (lam cto_acc_56
                                                                    [(lam cto_empty_70
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_empty_70
                                                                    (delay
                                                                    cto_acc_56)
                                                                    (delay
                                                                    [(lam cto_head_59
                                                                    [(lam pair_91
                                                                    [(lam cto_toflds_60
                                                                    [(lam cto_addr_61
                                                                    [(lam pair_87
                                                                    [(lam cto_aflds_62
                                                                    [(lam cto_cred_63
                                                                    [(lam cto_cpair_64
                                                                    [(lam cto_ctag_65
                                                                    [(lam cto_isscr_71
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_isscr_71
                                                                    (delay
                                                                    [(lam cto_cflds_66
                                                                    [(lam cto_hash_67
                                                                    [(lam cto_hashe_72
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    cto_hashe_72
                                                                    (delay
                                                                    [(lam cto_acc1_68
                                                                    [(lam cto_tail_69
                                                                    [cto_self_54
                                                                    cto_tail_69
                                                                    cto_acc1_68])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_55]])
                                                                    [(builtin addInteger)
                                                                    cto_acc_56
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam cto_tail_69
                                                                    [cto_self_54
                                                                    cto_tail_69
                                                                    cto_acc_56])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_55]])]))
                                                                    [(builtin equalsData)
                                                                    cto_hash_67
                                                                    AUCTION_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_cflds_66]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    cto_cpair_64]])
                                                                    (delay
                                                                    [(lam cto_tail_69
                                                                    [cto_self_54
                                                                    cto_tail_69
                                                                    cto_acc_56])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    cto_lst_55]])]))
                                                                    [(builtin equalsInteger)
                                                                    cto_ctag_65
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    cto_cpair_64]])
                                                                    [(builtin unConstrData)
                                                                    cto_cred_63]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_aflds_62]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_87]])
                                                                    [(builtin unConstrData)
                                                                    cto_addr_61]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_toflds_60]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_91]])
                                                                    [(builtin unConstrData)
                                                                    cto_head_59]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    cto_lst_55]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    cto_lst_55]])))]])
                                                                    [(builtin unListData)
                                                                    cto_outs_d_51]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_98]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_97]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_96]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_102]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]]])]))]))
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
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]]]]]]])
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
                                                         AUCTION_CONTEXT]])
                                                   (delay
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         [(lam cc_unwrapped_959
                                                            [(builtin equalsInteger)
                                                              cc_unwrapped_959
                                                              (con integer 1)])
                                                           [(builtin unIData)
                                                             [(force
                                                                (builtin headList))
                                                               [(force
                                                                  (force
                                                                    (builtin sndPair)))
                                                                 [(builtin unConstrData)
                                                                   AUCTION_REDEEMER]]]]]
                                                         (delay
                                                           [(lam time_ctx_pair
                                                              [(lam time_ctx_fields
                                                                 [(lam tl_546
                                                                    [(lam tl_547
                                                                    [(lam tl_548
                                                                    [(lam tl_549
                                                                    [(lam tl_550
                                                                    [(lam tl_551
                                                                    [(lam tl_552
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
                                                                    [(lam deadline_531_int_532
                                                                    [(lam time_valid_534
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_534
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_563_int_567
                                                                    [(lam y_564_int_568
                                                                    [(builtin lessThanInteger)
                                                                    x_563_int_567
                                                                    y_564_int_568])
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
                                                                    AUCTION_DATUM]]]]]]]]])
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
                                                                    AUCTION_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_WINNER_ASSET
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_667_int_670
                                                                    [(builtin lessThanInteger)
                                                                    WS_WINNER_ASSET
                                                                    y_667_int_670])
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
                                                                    AUCTION_DATUM]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_SELLER_LOV
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_772_int_775
                                                                    [(builtin lessThanInteger)
                                                                    WS_SELLER_LOV
                                                                    y_772_int_775])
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
                                                                    AUCTION_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam vpp_policy_b_684
                                                                    [(lam vpp_name_b_685
                                                                    [(lam pair_768
                                                                    [(lam txfields_762
                                                                    [(lam tl_763
                                                                    [(lam tl_764
                                                                    [(lam vpp_outs_d_676
                                                                    [(lam vpp_outs_l_677
                                                                    [(lam vpp_walker_678
                                                                    [vpp_walker_678
                                                                    vpp_outs_l_677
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
                                                                    (lam vpp_self_679
                                                                    (lam vpp_lst_680
                                                                    (lam vpp_acc_681
                                                                    [(lam vpp_empty_700
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_700
                                                                    (delay
                                                                    vpp_acc_681)
                                                                    (delay
                                                                    [(lam vpp_head_686
                                                                    [(lam pair_757
                                                                    [(lam vpp_oflds_687
                                                                    [(lam vpp_addr_688
                                                                    [(lam pair_753
                                                                    [(lam vpp_aflds_689
                                                                    [(lam vpp_cred_690
                                                                    [(lam vpp_cpair_691
                                                                    [(lam vpp_ctag_692
                                                                    [(lam vpp_ispk_701
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_701
                                                                    (delay
                                                                    [(lam vpp_cflds_693
                                                                    [(lam vpp_apkh_694
                                                                    [(lam vpp_match_702
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_702
                                                                    (delay
                                                                    [(lam tl_743
                                                                    [(lam vpp_val_695
                                                                    [(lam vpp_outer_696
                                                                    [(lam vpp_amt_697
                                                                    [(lam vpp_acc1_698
                                                                    [(lam vpp_tail_699
                                                                    [vpp_self_679
                                                                    vpp_tail_699
                                                                    vpp_acc1_698])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_680]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_681
                                                                    vpp_amt_697]])
                                                                    [(lam lookup_fn_729
                                                                    [lookup_fn_729
                                                                    vpp_outer_696])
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
                                                                    (lam lookup_lst_730
                                                                    [(lam lookup_empty_731
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_731
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_732
                                                                    [(lam lookup_key_733
                                                                    [(lam lookup_match_734
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_734
                                                                    (delay
                                                                    [(lam voa_inner_m_710
                                                                    [(lam voa_inner_p_711
                                                                    [(lam lookup_fn_715
                                                                    [lookup_fn_715
                                                                    voa_inner_p_711])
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
                                                                    (lam lookup_lst_716
                                                                    [(lam lookup_empty_717
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_717
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_718
                                                                    [(lam lookup_key_719
                                                                    [(lam lookup_match_720
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_720
                                                                    (delay
                                                                    [(lam voa_amount_d_712
                                                                    [(builtin unIData)
                                                                    voa_amount_d_712])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_718]])
                                                                    (delay
                                                                    [(lam lookup_tail_721
                                                                    [lookup_self
                                                                    lookup_tail_721])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_716]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_719
                                                                    vpp_name_b_685]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_718]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_716]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_716]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_710]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_732]])
                                                                    (delay
                                                                    [(lam lookup_tail_735
                                                                    [lookup_self
                                                                    lookup_tail_735])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_730]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_733
                                                                    vpp_policy_b_684]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_732]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_730]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_730]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_695]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_743]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_687]])
                                                                    (delay
                                                                    [(lam vpp_tail_699
                                                                    [vpp_self_679
                                                                    vpp_tail_699
                                                                    vpp_acc_681])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_680]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_694
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_693]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_691]])
                                                                    (delay
                                                                    [(lam vpp_tail_699
                                                                    [vpp_self_679
                                                                    vpp_tail_699
                                                                    vpp_acc_681])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_680]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_692
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_691]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_690]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_689]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_753]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_688]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_687]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_757]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_686]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_680]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_680]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_676]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_764]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_763]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_762]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_768]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]])]))
                                                                    [(lam pair_663
                                                                    [(lam txfields_657
                                                                    [(lam tl_658
                                                                    [(lam tl_659
                                                                    [(lam vpp_outs_d_571
                                                                    [(lam vpp_outs_l_572
                                                                    [(lam vpp_walker_573
                                                                    [vpp_walker_573
                                                                    vpp_outs_l_572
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
                                                                    (lam vpp_self_574
                                                                    (lam vpp_lst_575
                                                                    (lam vpp_acc_576
                                                                    [(lam vpp_empty_595
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_595
                                                                    (delay
                                                                    vpp_acc_576)
                                                                    (delay
                                                                    [(lam vpp_head_581
                                                                    [(lam pair_652
                                                                    [(lam vpp_oflds_582
                                                                    [(lam vpp_addr_583
                                                                    [(lam pair_648
                                                                    [(lam vpp_aflds_584
                                                                    [(lam vpp_cred_585
                                                                    [(lam vpp_cpair_586
                                                                    [(lam vpp_ctag_587
                                                                    [(lam vpp_ispk_596
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_596
                                                                    (delay
                                                                    [(lam vpp_cflds_588
                                                                    [(lam vpp_apkh_589
                                                                    [(lam vpp_match_597
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_597
                                                                    (delay
                                                                    [(lam tl_638
                                                                    [(lam vpp_val_590
                                                                    [(lam vpp_outer_591
                                                                    [(lam vpp_amt_592
                                                                    [(lam vpp_acc1_593
                                                                    [(lam vpp_tail_594
                                                                    [vpp_self_574
                                                                    vpp_tail_594
                                                                    vpp_acc1_593])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_575]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_576
                                                                    vpp_amt_592]])
                                                                    [(lam lookup_fn_624
                                                                    [lookup_fn_624
                                                                    vpp_outer_591])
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
                                                                    [(lam voa_inner_m_605
                                                                    [(lam voa_inner_p_606
                                                                    [(lam lookup_fn_610
                                                                    [lookup_fn_610
                                                                    voa_inner_p_606])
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
                                                                    (lam lookup_lst_611
                                                                    [(lam lookup_empty_612
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_612
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_613
                                                                    [(lam lookup_key_614
                                                                    [(lam lookup_match_615
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_615
                                                                    (delay
                                                                    [(lam voa_amount_d_607
                                                                    [(builtin unIData)
                                                                    voa_amount_d_607])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_613]])
                                                                    (delay
                                                                    [(lam lookup_tail_616
                                                                    [lookup_self
                                                                    lookup_tail_616])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_611]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_614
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
                                                                    AUCTION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_613]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_611]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_611]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_605]])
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
                                                                    AUCTION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_627]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_625]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_625]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_590]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_638]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_582]])
                                                                    (delay
                                                                    [(lam vpp_tail_594
                                                                    [vpp_self_574
                                                                    vpp_tail_594
                                                                    vpp_acc_576])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_575]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_589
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
                                                                    AUCTION_DATUM]]]]]]]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_588]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_586]])
                                                                    (delay
                                                                    [(lam vpp_tail_594
                                                                    [vpp_self_574
                                                                    vpp_tail_594
                                                                    vpp_acc_576])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_575]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_587
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_586]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_585]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_584]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_648]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_583]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_582]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_652]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_581]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_575]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_575]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_571]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_659]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_658]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_657]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_663]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]]])]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_531_int_532
                                                                    time_range_start]])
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
                                                                    AUCTION_DATUM]]]]]]]]]])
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
                                                                    tl_552]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_551]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_550]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_549]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_548]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_547]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_546]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                [(force
                                                                   (force
                                                                    (builtin sndPair)))
                                                                  time_ctx_pair]])
                                                             [(builtin unConstrData)
                                                               AUCTION_CONTEXT]])
                                                         (delay
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               [(lam cc_unwrapped_954
                                                                  [(builtin equalsInteger)
                                                                    cc_unwrapped_954
                                                                    (con integer 2)])
                                                                 [(builtin unIData)
                                                                   [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_REDEEMER]]]]]
                                                               (delay
                                                                 [(lam time_ctx_pair
                                                                    [(lam time_ctx_fields
                                                                    [(lam tl_792
                                                                    [(lam tl_793
                                                                    [(lam tl_794
                                                                    [(lam tl_795
                                                                    [(lam tl_796
                                                                    [(lam tl_797
                                                                    [(lam tl_798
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
                                                                    [(lam deadline_777_int_778
                                                                    [(lam time_valid_780
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    time_valid_780
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam x_809_int_813
                                                                    [(lam eq_result_814
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    eq_result_814
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    [(builtin equalsInteger)
                                                                    x_809_int_813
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
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ignore_950
                                                                    [(lam WS_SELLER_ASSET
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam y_945_int_948
                                                                    [(builtin lessThanInteger)
                                                                    WS_SELLER_ASSET
                                                                    y_945_int_948])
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
                                                                    AUCTION_DATUM]]]]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(lam pair_941
                                                                    [(lam txfields_935
                                                                    [(lam tl_936
                                                                    [(lam tl_937
                                                                    [(lam vpp_outs_d_849
                                                                    [(lam vpp_outs_l_850
                                                                    [(lam vpp_walker_851
                                                                    [vpp_walker_851
                                                                    vpp_outs_l_850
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
                                                                    (lam vpp_self_852
                                                                    (lam vpp_lst_853
                                                                    (lam vpp_acc_854
                                                                    [(lam vpp_empty_873
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_empty_873
                                                                    (delay
                                                                    vpp_acc_854)
                                                                    (delay
                                                                    [(lam vpp_head_859
                                                                    [(lam pair_930
                                                                    [(lam vpp_oflds_860
                                                                    [(lam vpp_addr_861
                                                                    [(lam pair_926
                                                                    [(lam vpp_aflds_862
                                                                    [(lam vpp_cred_863
                                                                    [(lam vpp_cpair_864
                                                                    [(lam vpp_ctag_865
                                                                    [(lam vpp_ispk_874
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_ispk_874
                                                                    (delay
                                                                    [(lam vpp_cflds_866
                                                                    [(lam vpp_apkh_867
                                                                    [(lam vpp_match_875
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    vpp_match_875
                                                                    (delay
                                                                    [(lam tl_916
                                                                    [(lam vpp_val_868
                                                                    [(lam vpp_outer_869
                                                                    [(lam vpp_amt_870
                                                                    [(lam vpp_acc1_871
                                                                    [(lam vpp_tail_872
                                                                    [vpp_self_852
                                                                    vpp_tail_872
                                                                    vpp_acc1_871])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_853]])
                                                                    [(builtin addInteger)
                                                                    vpp_acc_854
                                                                    vpp_amt_870]])
                                                                    [(lam lookup_fn_902
                                                                    [lookup_fn_902
                                                                    vpp_outer_869])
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
                                                                    (lam lookup_lst_903
                                                                    [(lam lookup_empty_904
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_904
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_905
                                                                    [(lam lookup_key_906
                                                                    [(lam lookup_match_907
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_907
                                                                    (delay
                                                                    [(lam voa_inner_m_883
                                                                    [(lam voa_inner_p_884
                                                                    [(lam lookup_fn_888
                                                                    [lookup_fn_888
                                                                    voa_inner_p_884])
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
                                                                    (lam lookup_lst_889
                                                                    [(lam lookup_empty_890
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_empty_890
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_891
                                                                    [(lam lookup_key_892
                                                                    [(lam lookup_match_893
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    lookup_match_893
                                                                    (delay
                                                                    [(lam voa_amount_d_885
                                                                    [(builtin unIData)
                                                                    voa_amount_d_885])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_891]])
                                                                    (delay
                                                                    [(lam lookup_tail_894
                                                                    [lookup_self
                                                                    lookup_tail_894])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_889]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_892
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
                                                                    AUCTION_DATUM]]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_891]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_889]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_889]]))]])
                                                                    [(builtin unMapData)
                                                                    voa_inner_m_883]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_905]])
                                                                    (delay
                                                                    [(lam lookup_tail_908
                                                                    [lookup_self
                                                                    lookup_tail_908])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lookup_lst_903]])]))
                                                                    [(builtin equalsData)
                                                                    lookup_key_906
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_905]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lookup_lst_903]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_903]]))]]])
                                                                    [(builtin unMapData)
                                                                    vpp_val_868]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_916]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_oflds_860]])
                                                                    (delay
                                                                    [(lam vpp_tail_872
                                                                    [vpp_self_852
                                                                    vpp_tail_872
                                                                    vpp_acc_854])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_853]])]))
                                                                    [(builtin equalsData)
                                                                    vpp_apkh_867
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_cflds_866]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    vpp_cpair_864]])
                                                                    (delay
                                                                    [(lam vpp_tail_872
                                                                    [vpp_self_852
                                                                    vpp_tail_872
                                                                    vpp_acc_854])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    vpp_lst_853]])]))
                                                                    [(builtin equalsInteger)
                                                                    vpp_ctag_865
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    vpp_cpair_864]])
                                                                    [(builtin unConstrData)
                                                                    vpp_cred_863]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_aflds_862]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_926]])
                                                                    [(builtin unConstrData)
                                                                    vpp_addr_861]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_oflds_860]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_930]])
                                                                    [(builtin unConstrData)
                                                                    vpp_head_859]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    vpp_lst_853]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    vpp_lst_853]])))]])
                                                                    [(builtin unListData)
                                                                    vpp_outs_d_849]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_937]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_936]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_935]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_941]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]]])
                                                                    [(lam pair_846
                                                                    [(lam txfields_828
                                                                    [(lam tl_829
                                                                    [(lam tl_830
                                                                    [(lam tl_831
                                                                    [(lam tl_832
                                                                    [(lam tl_833
                                                                    [(lam tl_834
                                                                    [(lam tl_835
                                                                    [(lam tl_836
                                                                    [(lam sig_data
                                                                    [(lam sig_list
                                                                    [(lam check_sig_818
                                                                    [check_sig_818
                                                                    sig_list
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    AUCTION_DATUM]]]])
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
                                                                    (lam sigs_816
                                                                    (lam pkh_817
                                                                    [(lam empty_820
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_820
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam sig_822
                                                                    [(lam match_824
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_824
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [(lam rest_826
                                                                    [self
                                                                    rest_826
                                                                    pkh_817])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    sigs_816]])]))
                                                                    [(builtin equalsData)
                                                                    sig_822
                                                                    pkh_817]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    sigs_816]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_816]])))]])
                                                                    [(builtin unListData)
                                                                    sig_data]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_836]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_835]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_834]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_833]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_832]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_831]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_830]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_829]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_828]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_846]])
                                                                    [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]]])]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lessThanInteger)
                                                                    deadline_777_int_778
                                                                    time_range_start]])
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
                                                                    AUCTION_DATUM]]]]]]]]]])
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
                                                                    tl_798]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_797]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_796]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_795]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_794]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_793]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_792]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    time_ctx_fields]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    time_ctx_pair]])
                                                                   [(builtin unConstrData)
                                                                    AUCTION_CONTEXT]])
                                                               (delay (error))]))]))]))
                                              [(builtin bData)
                                                (con bytestring #abababababababababababababababababababababababababababcd)]])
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