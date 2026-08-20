(program 1.1.0 (lam ctx
  [(lam HEAD_SCRIPT
    [(lam script_cred_nil_666
      [(lam script_cred_fields_667
        [(lam selected_script_cred_1
          [(lam v3_ctx_pair
            [(lam v3_ctx_tag
              [(lam v3_shape_tag_equal_660
                (force [(force (builtin ifThenElse)) v3_shape_tag_equal_660 (delay [(lam v3_ctx_fields
                    [(lam v3_shape_tail_649
                      [(lam HEAD_TRANSACTION
                        [(lam v3_shape_tail_650
                          [(lam HEAD_REDEEMER
                            [(lam v3_shape_tail_651
                              [(lam SCRIPT_INFO
                                [(lam v3_shape_is_null_652
                                  (force [(force (builtin ifThenElse)) v3_shape_is_null_652 (delay [(lam v3_txinfo_pair
                                      [(lam v3_txinfo_tag
                                        [(lam v3_shape_tag_equal_644
                                          (force [(force (builtin ifThenElse)) v3_shape_tag_equal_644 (delay [(lam v3_txinfo_fields
                                              [(lam v3_shape_tail_610
                                                [(lam v3_shape_tail_611
                                                  [(lam v3_shape_tail_612
                                                    [(lam v3_shape_tail_613
                                                      [(lam v3_shape_tail_614
                                                        [(lam v3_shape_tail_615
                                                          [(lam v3_shape_tail_616
                                                            [(lam v3_shape_tail_617
                                                              [(lam v3_shape_tail_618
                                                                [(lam v3_shape_tail_619
                                                                  [(lam v3_shape_tail_620
                                                                    [(lam v3_shape_tail_621
                                                                      [(lam v3_shape_tail_622
                                                                        [(lam v3_shape_tail_623
                                                                          [(lam v3_shape_tail_624
                                                                            [(lam v3_shape_tail_625
                                                                              [(lam v3_shape_is_null_626
                                                                                (force [(force (builtin ifThenElse)) v3_shape_is_null_626 (delay [(lam v3_si_pair
                                                                                    [(lam v3_si_tag
                                                                                      [(lam v3_shape_tag_equal_605
                                                                                        (force [(force (builtin ifThenElse)) v3_shape_tag_equal_605 (delay [(lam v3_si_fields
                                                                                            [(lam v3_shape_tail_597
                                                                                              [(lam v3_shape_tail_598
                                                                                                [(lam v3_maybeDatum
                                                                                                  [(lam v3_shape_is_null_599
                                                                                                    (force [(force (builtin ifThenElse)) v3_shape_is_null_599 (delay [(lam v3_md_pair
                                                                                                        [(lam v3_md_tag
                                                                                                          [(lam v3_shape_tag_equal_592
                                                                                                            (force [(force (builtin ifThenElse)) v3_shape_tag_equal_592 (delay [(lam v3_md_fields
                                                                                                                [(lam v3_shape_tail_587
                                                                                                                  [(lam HEAD_DATUM
                                                                                                                    [(lam v3_shape_is_null_588
                                                                                                                      (force [(force (builtin ifThenElse)) v3_shape_is_null_588 (delay (force [(force (builtin ifThenElse)) [(lam cc_var_583
                                                                                                                            [(lam cc_unwrapped_584
                                                                                                                              [(builtin equalsInteger) cc_unwrapped_584 (con integer 0)])
                                                                                                                              [(builtin unIData) cc_var_583]])
                                                                                                                            [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_REDEEMER]]]] (delay (force [(force (builtin ifThenElse)) [(lam not_result_7
                                                                                                                              (force [(force (builtin ifThenElse)) not_result_7 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                              [(lam cc_var_4
                                                                                                                                [(lam cc_unwrapped_5
                                                                                                                                  [(builtin equalsInteger) cc_unwrapped_5 (con integer 0)])
                                                                                                                                  [(builtin unIData) cc_var_4]])
                                                                                                                                [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]]]]] (delay (error)) (delay [(lam link_fields_cached_head_redeemer_8
                                                                                                                              (force [(force (builtin ifThenElse)) [(lam x_13
                                                                                                                                  [(lam x_13_int_17
                                                                                                                                    [(builtin lessThanInteger) (con integer 0) x_13_int_17])
                                                                                                                                    [(builtin unIData) x_13]])
                                                                                                                                  [(lam link_record_tail_19
                                                                                                                                    [(force (builtin headList)) link_record_tail_19])
                                                                                                                                    [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]] (delay [(lam link_fields_cached_head_datum_23
                                                                                                                                  (force [(force (builtin ifThenElse)) [(lam boolneg_54
                                                                                                                                      (force [(force (builtin ifThenElse)) boolneg_54 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                      [(lam fnarg_uw_46
                                                                                                                                        [(lam fnarg_uw_47
                                                                                                                                          [(lam fnarg_uw_48
                                                                                                                                            [(builtin verifyEd25519Signature) fnarg_uw_46 fnarg_uw_47 fnarg_uw_48])
                                                                                                                                            [(builtin unBData) [(lam link_record_tail_38
                                                                                                                                                [(lam link_record_tail_39
                                                                                                                                                  [(lam link_record_tail_40
                                                                                                                                                    [(force (builtin headList)) link_record_tail_40])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_39]])
                                                                                                                                                  [(force (builtin tailList)) link_record_tail_38]])
                                                                                                                                                [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                          [(builtin unBData) [(lam link_record_tail_32
                                                                                                                                              [(lam link_record_tail_33
                                                                                                                                                [(force (builtin headList)) link_record_tail_33])
                                                                                                                                                [(force (builtin tailList)) link_record_tail_32]])
                                                                                                                                              [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                        [(builtin unBData) [(lam link_record_tail_28
                                                                                                                                            [(force (builtin headList)) link_record_tail_28])
                                                                                                                                            [(force (builtin tailList)) link_fields_cached_head_datum_23]]]]] (delay (error)) (delay (force [(force (builtin ifThenElse)) [(lam boolneg_85
                                                                                                                                        (force [(force (builtin ifThenElse)) boolneg_85 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                        [(lam fnarg_uw_77
                                                                                                                                          [(lam fnarg_uw_78
                                                                                                                                            [(lam fnarg_uw_79
                                                                                                                                              [(builtin verifyEd25519Signature) fnarg_uw_77 fnarg_uw_78 fnarg_uw_79])
                                                                                                                                              [(builtin unBData) [(lam link_record_tail_67
                                                                                                                                                  [(lam link_record_tail_68
                                                                                                                                                    [(lam link_record_tail_69
                                                                                                                                                      [(lam link_record_tail_70
                                                                                                                                                        [(force (builtin headList)) link_record_tail_70])
                                                                                                                                                        [(force (builtin tailList)) link_record_tail_69]])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_68]])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_67]])
                                                                                                                                                  [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                            [(builtin unBData) [(lam link_record_tail_61
                                                                                                                                                [(lam link_record_tail_62
                                                                                                                                                  [(force (builtin headList)) link_record_tail_62])
                                                                                                                                                  [(force (builtin tailList)) link_record_tail_61]])
                                                                                                                                                [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                          [(builtin unBData) [(lam link_record_tail_55
                                                                                                                                              [(lam link_record_tail_56
                                                                                                                                                [(force (builtin headList)) link_record_tail_56])
                                                                                                                                                [(force (builtin tailList)) link_record_tail_55]])
                                                                                                                                              [(force (builtin tailList)) link_fields_cached_head_datum_23]]]]] (delay (error)) (delay (force [(force (builtin ifThenElse)) [(lam boolneg_120
                                                                                                                                          (force [(force (builtin ifThenElse)) boolneg_120 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                          [(lam fnarg_uw_112
                                                                                                                                            [(lam fnarg_uw_113
                                                                                                                                              [(lam fnarg_uw_114
                                                                                                                                                [(builtin verifyEd25519Signature) fnarg_uw_112 fnarg_uw_113 fnarg_uw_114])
                                                                                                                                                [(builtin unBData) [(lam link_record_tail_100
                                                                                                                                                    [(lam link_record_tail_101
                                                                                                                                                      [(lam link_record_tail_102
                                                                                                                                                        [(lam link_record_tail_103
                                                                                                                                                          [(lam link_record_tail_104
                                                                                                                                                            [(force (builtin headList)) link_record_tail_104])
                                                                                                                                                            [(force (builtin tailList)) link_record_tail_103]])
                                                                                                                                                          [(force (builtin tailList)) link_record_tail_102]])
                                                                                                                                                        [(force (builtin tailList)) link_record_tail_101]])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_100]])
                                                                                                                                                    [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                              [(builtin unBData) [(lam link_record_tail_94
                                                                                                                                                  [(lam link_record_tail_95
                                                                                                                                                    [(force (builtin headList)) link_record_tail_95])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_94]])
                                                                                                                                                  [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                            [(builtin unBData) [(lam link_record_tail_86
                                                                                                                                                [(lam link_record_tail_87
                                                                                                                                                  [(lam link_record_tail_88
                                                                                                                                                    [(force (builtin headList)) link_record_tail_88])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_87]])
                                                                                                                                                  [(force (builtin tailList)) link_record_tail_86]])
                                                                                                                                                [(force (builtin tailList)) link_fields_cached_head_datum_23]]]]] (delay (error)) (delay [(lam WS_NOW
                                                                                                                                          [(lam WS_NEW_DEADLINE
                                                                                                                                            [(lam WS_NEW_VERSION_uw_158
                                                                                                                                              [(lam WS_NEW_DIGEST_uw_166
                                                                                                                                                [(lam WS_OUT_COUNT
                                                                                                                                                  (force [(force (builtin ifThenElse)) [(builtin equalsInteger) WS_OUT_COUNT (con integer 1)] (delay [(lam voa_cached_toflds_482
                                                                                                                                                      [(lam ash_addr_503
                                                                                                                                                        [(lam ash_addr_pair_504
                                                                                                                                                          [(lam ash_addr_fields_505
                                                                                                                                                            [(lam ash_pc_506
                                                                                                                                                              [(lam ash_cred_eq_516
                                                                                                                                                                (force [(force (builtin ifThenElse)) ash_cred_eq_516 (delay [(lam adatum_f_533
                                                                                                                                                                    [(lam adatum_f_534
                                                                                                                                                                      [(lam adatum_f_535
                                                                                                                                                                        [(lam adatum_f_536
                                                                                                                                                                          [(lam adatum_f_537
                                                                                                                                                                            [(lam adatum_f_538
                                                                                                                                                                              [(lam adatum_f_539
                                                                                                                                                                                [(lam adatum_f_540
                                                                                                                                                                                  [(lam adatum_nil_527
                                                                                                                                                                                    [(lam adatum_l_541
                                                                                                                                                                                      [(lam adatum_l_542
                                                                                                                                                                                        [(lam adatum_l_543
                                                                                                                                                                                          [(lam adatum_l_544
                                                                                                                                                                                            [(lam adatum_l_545
                                                                                                                                                                                              [(lam adatum_l_546
                                                                                                                                                                                                [(lam adatum_l_547
                                                                                                                                                                                                  [(lam adatum_l_548
                                                                                                                                                                                                    [(lam adatum_exp_530
                                                                                                                                                                                                      [(lam tl_552
                                                                                                                                                                                                        [(lam tl_553
                                                                                                                                                                                                          [(lam outdatum_523
                                                                                                                                                                                                            [(lam dpair_524
                                                                                                                                                                                                              [(lam dfields_525
                                                                                                                                                                                                                [(lam adatum_526
                                                                                                                                                                                                                  [(lam eq_531
                                                                                                                                                                                                                    (force [(force (builtin ifThenElse)) eq_531 (delay (con unit ())) (delay (error))]))
                                                                                                                                                                                                                    [(builtin equalsData) adatum_526 adatum_exp_530]])
                                                                                                                                                                                                                  [(force (builtin headList)) dfields_525]])
                                                                                                                                                                                                                [(force (force (builtin sndPair))) dpair_524]])
                                                                                                                                                                                                              [(builtin unConstrData) outdatum_523]])
                                                                                                                                                                                                            [(force (builtin headList)) tl_553]])
                                                                                                                                                                                                          [(force (builtin tailList)) tl_552]])
                                                                                                                                                                                                        [(force (builtin tailList)) voa_cached_toflds_482]])
                                                                                                                                                                                                      [(builtin constrData) (con integer 0) adatum_l_548]])
                                                                                                                                                                                                    [(force (builtin mkCons)) adatum_f_533 adatum_l_547]])
                                                                                                                                                                                                  [(force (builtin mkCons)) adatum_f_534 adatum_l_546]])
                                                                                                                                                                                                [(force (builtin mkCons)) adatum_f_535 adatum_l_545]])
                                                                                                                                                                                              [(force (builtin mkCons)) adatum_f_536 adatum_l_544]])
                                                                                                                                                                                            [(force (builtin mkCons)) adatum_f_537 adatum_l_543]])
                                                                                                                                                                                          [(force (builtin mkCons)) adatum_f_538 adatum_l_542]])
                                                                                                                                                                                        [(force (builtin mkCons)) adatum_f_539 adatum_l_541]])
                                                                                                                                                                                      [(force (builtin mkCons)) adatum_f_540 adatum_nil_527]])
                                                                                                                                                                                    [(builtin mkNilData) (con unit ())]])
                                                                                                                                                                                  [(builtin iData) WS_NEW_DEADLINE]])
                                                                                                                                                                                [(builtin bData) WS_NEW_DIGEST_uw_166]])
                                                                                                                                                                              [(builtin iData) WS_NEW_VERSION_uw_158]])
                                                                                                                                                                            [(builtin iData) (con integer 1)]])
                                                                                                                                                                          [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]]])
                                                                                                                                                                        [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]])
                                                                                                                                                                      [(force (builtin headList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]])
                                                                                                                                                                    [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]) (delay (error))]))
                                                                                                                                                                [(builtin equalsData) ash_pc_506 selected_script_cred_1]])
                                                                                                                                                              [(force (builtin headList)) ash_addr_fields_505]])
                                                                                                                                                            [(force (force (builtin sndPair))) ash_addr_pair_504]])
                                                                                                                                                          [(builtin unConstrData) ash_addr_503]])
                                                                                                                                                        [(force (builtin headList)) voa_cached_toflds_482]])
                                                                                                                                                      [(lam pair_498
                                                                                                                                                        [(lam txfields_492
                                                                                                                                                          [(lam tl_493
                                                                                                                                                            [(lam tl_494
                                                                                                                                                              [(lam voa_outs_d_483
                                                                                                                                                                [(lam voa_outs_l_484
                                                                                                                                                                  [(lam voa_out_485
                                                                                                                                                                    [(lam pair_487
                                                                                                                                                                      [(force (force (builtin sndPair))) pair_487])
                                                                                                                                                                      [(builtin unConstrData) voa_out_485]])
                                                                                                                                                                    [(force (builtin headList)) voa_outs_l_484]])
                                                                                                                                                                  [(builtin unListData) voa_outs_d_483]])
                                                                                                                                                                [(force (builtin headList)) tl_494]])
                                                                                                                                                              [(force (builtin tailList)) tl_493]])
                                                                                                                                                            [(force (builtin tailList)) txfields_492]])
                                                                                                                                                          [(force (force (builtin sndPair))) pair_498]])
                                                                                                                                                        [(builtin unConstrData) HEAD_TRANSACTION]]]) (delay (error))]))
                                                                                                                                                  [(lam pair_475
                                                                                                                                                    [(lam txfields_469
                                                                                                                                                      [(lam tl_470
                                                                                                                                                        [(lam tl_471
                                                                                                                                                          [(lam cto_outs_d_424
                                                                                                                                                            [(lam cto_outs_l_425
                                                                                                                                                              [(lam cto_walker_426
                                                                                                                                                                [cto_walker_426 cto_outs_l_425 (con integer 0)])
                                                                                                                                                                [(lam f
                                                                                                                                                                  [(lam x
                                                                                                                                                                    [f (lam v
                                                                                                                                                                        [x x v])])
                                                                                                                                                                    (lam x
                                                                                                                                                                      [f (lam v
                                                                                                                                                                          [x x v])])])
                                                                                                                                                                  (lam cto_self_427
                                                                                                                                                                    (lam cto_lst_428
                                                                                                                                                                      (lam cto_acc_429
                                                                                                                                                                        [(lam cto_empty_443
                                                                                                                                                                          (force [(force (builtin ifThenElse)) cto_empty_443 (delay cto_acc_429) (delay [(lam cto_head_432
                                                                                                                                                                              [(lam pair_464
                                                                                                                                                                                [(lam cto_toflds_433
                                                                                                                                                                                  [(lam cto_addr_434
                                                                                                                                                                                    [(lam pair_460
                                                                                                                                                                                      [(lam cto_aflds_435
                                                                                                                                                                                        [(lam cto_cred_436
                                                                                                                                                                                          [(lam cto_cpair_437
                                                                                                                                                                                            [(lam cto_ctag_438
                                                                                                                                                                                              [(lam cto_isscr_444
                                                                                                                                                                                                (force [(force (builtin ifThenElse)) cto_isscr_444 (delay [(lam cto_cflds_439
                                                                                                                                                                                                    [(lam cto_hash_440
                                                                                                                                                                                                      [(lam cto_hashe_445
                                                                                                                                                                                                        (force [(force (builtin ifThenElse)) cto_hashe_445 (delay [(lam cto_acc1_441
                                                                                                                                                                                                            [(lam cto_tail_442
                                                                                                                                                                                                              [cto_self_427 cto_tail_442 cto_acc1_441])
                                                                                                                                                                                                              [(force (builtin tailList)) cto_lst_428]])
                                                                                                                                                                                                            [(builtin addInteger) cto_acc_429 (con integer 1)]]) (delay [(lam cto_tail_442
                                                                                                                                                                                                            [cto_self_427 cto_tail_442 cto_acc_429])
                                                                                                                                                                                                            [(force (builtin tailList)) cto_lst_428]])]))
                                                                                                                                                                                                        [(builtin equalsData) cto_hash_440 HEAD_SCRIPT]])
                                                                                                                                                                                                      [(force (builtin headList)) cto_cflds_439]])
                                                                                                                                                                                                    [(force (force (builtin sndPair))) cto_cpair_437]]) (delay [(lam cto_tail_442
                                                                                                                                                                                                    [cto_self_427 cto_tail_442 cto_acc_429])
                                                                                                                                                                                                    [(force (builtin tailList)) cto_lst_428]])]))
                                                                                                                                                                                                [(builtin equalsInteger) cto_ctag_438 (con integer 1)]])
                                                                                                                                                                                              [(force (force (builtin fstPair))) cto_cpair_437]])
                                                                                                                                                                                            [(builtin unConstrData) cto_cred_436]])
                                                                                                                                                                                          [(force (builtin headList)) cto_aflds_435]])
                                                                                                                                                                                        [(force (force (builtin sndPair))) pair_460]])
                                                                                                                                                                                      [(builtin unConstrData) cto_addr_434]])
                                                                                                                                                                                    [(force (builtin headList)) cto_toflds_433]])
                                                                                                                                                                                  [(force (force (builtin sndPair))) pair_464]])
                                                                                                                                                                                [(builtin unConstrData) cto_head_432]])
                                                                                                                                                                              [(force (builtin headList)) cto_lst_428]])]))
                                                                                                                                                                          [(force (builtin nullList)) cto_lst_428]])))]])
                                                                                                                                                              [(builtin unListData) cto_outs_d_424]])
                                                                                                                                                            [(force (builtin headList)) tl_471]])
                                                                                                                                                          [(force (builtin tailList)) tl_470]])
                                                                                                                                                        [(force (builtin tailList)) txfields_469]])
                                                                                                                                                      [(force (force (builtin sndPair))) pair_475]])
                                                                                                                                                    [(builtin unConstrData) HEAD_TRANSACTION]]])
                                                                                                                                                [(builtin unBData) [(lam link_record_tail_160
                                                                                                                                                    [(lam link_record_tail_161
                                                                                                                                                      [(force (builtin headList)) link_record_tail_161])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_160]])
                                                                                                                                                    [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                              [(builtin unIData) [(lam link_record_tail_154
                                                                                                                                                  [(force (builtin headList)) link_record_tail_154])
                                                                                                                                                  [(force (builtin tailList)) link_fields_cached_head_redeemer_8]]]])
                                                                                                                                            [(builtin addInteger) WS_NOW (con integer 100)]])
                                                                                                                                          [(lam vt_ctx_pair
                                                                                                                                            [(lam vt_ctx_fields
                                                                                                                                              [(lam tl_133
                                                                                                                                                [(lam tl_134
                                                                                                                                                  [(lam tl_135
                                                                                                                                                    [(lam tl_136
                                                                                                                                                      [(lam tl_137
                                                                                                                                                        [(lam tl_138
                                                                                                                                                          [(lam tl_139
                                                                                                                                                            [(lam vt_vr_data
                                                                                                                                                              [(lam vt_vr_pair
                                                                                                                                                                [(lam vt_vr_fields
                                                                                                                                                                  [(lam vt_ub_tail
                                                                                                                                                                    [(lam vt_ub_data
                                                                                                                                                                      [(lam vt_ub_pair
                                                                                                                                                                        [(lam vt_ub_fields
                                                                                                                                                                          [(lam vt_ext_data
                                                                                                                                                                            [(lam vt_ext_pair
                                                                                                                                                                              [(lam vt_ext_fields
                                                                                                                                                                                [(lam vt_val_data
                                                                                                                                                                                  [(builtin unIData) vt_val_data])
                                                                                                                                                                                  [(force (builtin headList)) vt_ext_fields]])
                                                                                                                                                                                [(force (force (builtin sndPair))) vt_ext_pair]])
                                                                                                                                                                              [(builtin unConstrData) vt_ext_data]])
                                                                                                                                                                            [(force (builtin headList)) vt_ub_fields]])
                                                                                                                                                                          [(force (force (builtin sndPair))) vt_ub_pair]])
                                                                                                                                                                        [(builtin unConstrData) vt_ub_data]])
                                                                                                                                                                      [(force (builtin headList)) vt_ub_tail]])
                                                                                                                                                                    [(force (builtin tailList)) vt_vr_fields]])
                                                                                                                                                                  [(force (force (builtin sndPair))) vt_vr_pair]])
                                                                                                                                                                [(builtin unConstrData) vt_vr_data]])
                                                                                                                                                              [(force (builtin headList)) tl_139]])
                                                                                                                                                            [(force (builtin tailList)) tl_138]])
                                                                                                                                                          [(force (builtin tailList)) tl_137]])
                                                                                                                                                        [(force (builtin tailList)) tl_136]])
                                                                                                                                                      [(force (builtin tailList)) tl_135]])
                                                                                                                                                    [(force (builtin tailList)) tl_134]])
                                                                                                                                                  [(force (builtin tailList)) tl_133]])
                                                                                                                                                [(force (builtin tailList)) vt_ctx_fields]])
                                                                                                                                              [(force (force (builtin sndPair))) vt_ctx_pair]])
                                                                                                                                            [(builtin unConstrData) HEAD_TRANSACTION]]])]))]))]))
                                                                                                                                  [(lam link_record_pair_24
                                                                                                                                    [(force (force (builtin sndPair))) link_record_pair_24])
                                                                                                                                    [(builtin unConstrData) HEAD_DATUM]]]) (delay (error))]))
                                                                                                                              [(lam link_record_pair_9
                                                                                                                                [(force (force (builtin sndPair))) link_record_pair_9])
                                                                                                                                [(builtin unConstrData) HEAD_REDEEMER]]])])) (delay (force [(force (builtin ifThenElse)) [(lam cc_var_578
                                                                                                                              [(lam cc_unwrapped_579
                                                                                                                                [(builtin equalsInteger) cc_unwrapped_579 (con integer 1)])
                                                                                                                                [(builtin unIData) cc_var_578]])
                                                                                                                              [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_REDEEMER]]]] (delay (force [(force (builtin ifThenElse)) [(lam not_result_173
                                                                                                                                (force [(force (builtin ifThenElse)) not_result_173 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                [(lam cc_var_170
                                                                                                                                  [(lam cc_unwrapped_171
                                                                                                                                    [(builtin equalsInteger) cc_unwrapped_171 (con integer 1)])
                                                                                                                                    [(builtin unIData) cc_var_170]])
                                                                                                                                  [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]]]]] (delay (error)) (delay [(lam link_fields_cached_head_datum_174
                                                                                                                                [(lam link_fields_cached_head_redeemer_179
                                                                                                                                  (force [(force (builtin ifThenElse)) [(lam x_184
                                                                                                                                      [(lam y_185
                                                                                                                                        [(lam x_184_int_188
                                                                                                                                          [(lam y_185_int_189
                                                                                                                                            [(builtin lessThanInteger) y_185_int_189 x_184_int_188])
                                                                                                                                            [(builtin unIData) y_185]])
                                                                                                                                          [(builtin unIData) x_184]])
                                                                                                                                        [(lam link_record_tail_192
                                                                                                                                          [(lam link_record_tail_193
                                                                                                                                            [(lam link_record_tail_194
                                                                                                                                              [(lam link_record_tail_195
                                                                                                                                                [(lam link_record_tail_196
                                                                                                                                                  [(force (builtin headList)) link_record_tail_196])
                                                                                                                                                  [(force (builtin tailList)) link_record_tail_195]])
                                                                                                                                                [(force (builtin tailList)) link_record_tail_194]])
                                                                                                                                              [(force (builtin tailList)) link_record_tail_193]])
                                                                                                                                            [(force (builtin tailList)) link_record_tail_192]])
                                                                                                                                          [(force (builtin tailList)) link_fields_cached_head_datum_174]]])
                                                                                                                                      [(lam link_record_tail_204
                                                                                                                                        [(force (builtin headList)) link_record_tail_204])
                                                                                                                                        [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]] (delay (force [(force (builtin ifThenElse)) [(lam boolneg_234
                                                                                                                                        (force [(force (builtin ifThenElse)) boolneg_234 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                        [(lam fnarg_uw_226
                                                                                                                                          [(lam fnarg_uw_227
                                                                                                                                            [(lam fnarg_uw_228
                                                                                                                                              [(builtin verifyEd25519Signature) fnarg_uw_226 fnarg_uw_227 fnarg_uw_228])
                                                                                                                                              [(builtin unBData) [(lam link_record_tail_218
                                                                                                                                                  [(lam link_record_tail_219
                                                                                                                                                    [(lam link_record_tail_220
                                                                                                                                                      [(force (builtin headList)) link_record_tail_220])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_219]])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_218]])
                                                                                                                                                  [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]])
                                                                                                                                            [(builtin unBData) [(lam link_record_tail_212
                                                                                                                                                [(lam link_record_tail_213
                                                                                                                                                  [(force (builtin headList)) link_record_tail_213])
                                                                                                                                                  [(force (builtin tailList)) link_record_tail_212]])
                                                                                                                                                [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]])
                                                                                                                                          [(builtin unBData) [(lam link_record_tail_208
                                                                                                                                              [(force (builtin headList)) link_record_tail_208])
                                                                                                                                              [(force (builtin tailList)) link_fields_cached_head_datum_174]]]]] (delay (error)) (delay (force [(force (builtin ifThenElse)) [(lam boolneg_265
                                                                                                                                          (force [(force (builtin ifThenElse)) boolneg_265 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                          [(lam fnarg_uw_257
                                                                                                                                            [(lam fnarg_uw_258
                                                                                                                                              [(lam fnarg_uw_259
                                                                                                                                                [(builtin verifyEd25519Signature) fnarg_uw_257 fnarg_uw_258 fnarg_uw_259])
                                                                                                                                                [(builtin unBData) [(lam link_record_tail_247
                                                                                                                                                    [(lam link_record_tail_248
                                                                                                                                                      [(lam link_record_tail_249
                                                                                                                                                        [(lam link_record_tail_250
                                                                                                                                                          [(force (builtin headList)) link_record_tail_250])
                                                                                                                                                          [(force (builtin tailList)) link_record_tail_249]])
                                                                                                                                                        [(force (builtin tailList)) link_record_tail_248]])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_247]])
                                                                                                                                                    [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]])
                                                                                                                                              [(builtin unBData) [(lam link_record_tail_241
                                                                                                                                                  [(lam link_record_tail_242
                                                                                                                                                    [(force (builtin headList)) link_record_tail_242])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_241]])
                                                                                                                                                  [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]])
                                                                                                                                            [(builtin unBData) [(lam link_record_tail_235
                                                                                                                                                [(lam link_record_tail_236
                                                                                                                                                  [(force (builtin headList)) link_record_tail_236])
                                                                                                                                                  [(force (builtin tailList)) link_record_tail_235]])
                                                                                                                                                [(force (builtin tailList)) link_fields_cached_head_datum_174]]]]] (delay (error)) (delay (force [(force (builtin ifThenElse)) [(lam boolneg_300
                                                                                                                                            (force [(force (builtin ifThenElse)) boolneg_300 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                            [(lam fnarg_uw_292
                                                                                                                                              [(lam fnarg_uw_293
                                                                                                                                                [(lam fnarg_uw_294
                                                                                                                                                  [(builtin verifyEd25519Signature) fnarg_uw_292 fnarg_uw_293 fnarg_uw_294])
                                                                                                                                                  [(builtin unBData) [(lam link_record_tail_280
                                                                                                                                                      [(lam link_record_tail_281
                                                                                                                                                        [(lam link_record_tail_282
                                                                                                                                                          [(lam link_record_tail_283
                                                                                                                                                            [(lam link_record_tail_284
                                                                                                                                                              [(force (builtin headList)) link_record_tail_284])
                                                                                                                                                              [(force (builtin tailList)) link_record_tail_283]])
                                                                                                                                                            [(force (builtin tailList)) link_record_tail_282]])
                                                                                                                                                          [(force (builtin tailList)) link_record_tail_281]])
                                                                                                                                                        [(force (builtin tailList)) link_record_tail_280]])
                                                                                                                                                      [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]])
                                                                                                                                                [(builtin unBData) [(lam link_record_tail_274
                                                                                                                                                    [(lam link_record_tail_275
                                                                                                                                                      [(force (builtin headList)) link_record_tail_275])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_274]])
                                                                                                                                                    [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]])
                                                                                                                                              [(builtin unBData) [(lam link_record_tail_266
                                                                                                                                                  [(lam link_record_tail_267
                                                                                                                                                    [(lam link_record_tail_268
                                                                                                                                                      [(force (builtin headList)) link_record_tail_268])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_267]])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_266]])
                                                                                                                                                  [(force (builtin tailList)) link_fields_cached_head_datum_174]]]]] (delay (error)) (delay [(lam WS_NOW
                                                                                                                                            (force [(force (builtin ifThenElse)) [(lam y_331
                                                                                                                                                [(lam y_331_int_334
                                                                                                                                                  [(builtin lessThanInteger) WS_NOW y_331_int_334])
                                                                                                                                                  [(builtin unIData) y_331]])
                                                                                                                                                [(lam link_record_tail_336
                                                                                                                                                  [(lam link_record_tail_337
                                                                                                                                                    [(lam link_record_tail_338
                                                                                                                                                      [(lam link_record_tail_339
                                                                                                                                                        [(lam link_record_tail_340
                                                                                                                                                          [(lam link_record_tail_341
                                                                                                                                                            [(lam link_record_tail_342
                                                                                                                                                              [(force (builtin headList)) link_record_tail_342])
                                                                                                                                                              [(force (builtin tailList)) link_record_tail_341]])
                                                                                                                                                            [(force (builtin tailList)) link_record_tail_340]])
                                                                                                                                                          [(force (builtin tailList)) link_record_tail_339]])
                                                                                                                                                        [(force (builtin tailList)) link_record_tail_338]])
                                                                                                                                                      [(force (builtin tailList)) link_record_tail_337]])
                                                                                                                                                    [(force (builtin tailList)) link_record_tail_336]])
                                                                                                                                                  [(force (builtin tailList)) link_fields_cached_head_datum_174]]] (delay [(lam WS_NEW_VERSION_uw_356
                                                                                                                                                [(lam WS_NEW_DIGEST_uw_364
                                                                                                                                                  [(lam WS_NEW_DEADLINE_uw_382
                                                                                                                                                    [(lam WS_OUT_COUNT
                                                                                                                                                      (force [(force (builtin ifThenElse)) [(builtin equalsInteger) WS_OUT_COUNT (con integer 1)] (delay [(lam voa_cached_toflds_482
                                                                                                                                                          [(lam ash_addr_503
                                                                                                                                                            [(lam ash_addr_pair_504
                                                                                                                                                              [(lam ash_addr_fields_505
                                                                                                                                                                [(lam ash_pc_506
                                                                                                                                                                  [(lam ash_cred_eq_516
                                                                                                                                                                    (force [(force (builtin ifThenElse)) ash_cred_eq_516 (delay [(lam adatum_f_533
                                                                                                                                                                        [(lam adatum_f_534
                                                                                                                                                                          [(lam adatum_f_535
                                                                                                                                                                            [(lam adatum_f_536
                                                                                                                                                                              [(lam adatum_f_537
                                                                                                                                                                                [(lam adatum_f_538
                                                                                                                                                                                  [(lam adatum_f_539
                                                                                                                                                                                    [(lam adatum_f_540
                                                                                                                                                                                      [(lam adatum_nil_527
                                                                                                                                                                                        [(lam adatum_l_541
                                                                                                                                                                                          [(lam adatum_l_542
                                                                                                                                                                                            [(lam adatum_l_543
                                                                                                                                                                                              [(lam adatum_l_544
                                                                                                                                                                                                [(lam adatum_l_545
                                                                                                                                                                                                  [(lam adatum_l_546
                                                                                                                                                                                                    [(lam adatum_l_547
                                                                                                                                                                                                      [(lam adatum_l_548
                                                                                                                                                                                                        [(lam adatum_exp_530
                                                                                                                                                                                                          [(lam tl_552
                                                                                                                                                                                                            [(lam tl_553
                                                                                                                                                                                                              [(lam outdatum_523
                                                                                                                                                                                                                [(lam dpair_524
                                                                                                                                                                                                                  [(lam dfields_525
                                                                                                                                                                                                                    [(lam adatum_526
                                                                                                                                                                                                                      [(lam eq_531
                                                                                                                                                                                                                        (force [(force (builtin ifThenElse)) eq_531 (delay (con unit ())) (delay (error))]))
                                                                                                                                                                                                                        [(builtin equalsData) adatum_526 adatum_exp_530]])
                                                                                                                                                                                                                      [(force (builtin headList)) dfields_525]])
                                                                                                                                                                                                                    [(force (force (builtin sndPair))) dpair_524]])
                                                                                                                                                                                                                  [(builtin unConstrData) outdatum_523]])
                                                                                                                                                                                                                [(force (builtin headList)) tl_553]])
                                                                                                                                                                                                              [(force (builtin tailList)) tl_552]])
                                                                                                                                                                                                            [(force (builtin tailList)) voa_cached_toflds_482]])
                                                                                                                                                                                                          [(builtin constrData) (con integer 0) adatum_l_548]])
                                                                                                                                                                                                        [(force (builtin mkCons)) adatum_f_533 adatum_l_547]])
                                                                                                                                                                                                      [(force (builtin mkCons)) adatum_f_534 adatum_l_546]])
                                                                                                                                                                                                    [(force (builtin mkCons)) adatum_f_535 adatum_l_545]])
                                                                                                                                                                                                  [(force (builtin mkCons)) adatum_f_536 adatum_l_544]])
                                                                                                                                                                                                [(force (builtin mkCons)) adatum_f_537 adatum_l_543]])
                                                                                                                                                                                              [(force (builtin mkCons)) adatum_f_538 adatum_l_542]])
                                                                                                                                                                                            [(force (builtin mkCons)) adatum_f_539 adatum_l_541]])
                                                                                                                                                                                          [(force (builtin mkCons)) adatum_f_540 adatum_nil_527]])
                                                                                                                                                                                        [(builtin mkNilData) (con unit ())]])
                                                                                                                                                                                      [(builtin iData) WS_NEW_DEADLINE_uw_382]])
                                                                                                                                                                                    [(builtin bData) WS_NEW_DIGEST_uw_364]])
                                                                                                                                                                                  [(builtin iData) WS_NEW_VERSION_uw_356]])
                                                                                                                                                                                [(builtin iData) (con integer 1)]])
                                                                                                                                                                              [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]]])
                                                                                                                                                                            [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]])
                                                                                                                                                                          [(force (builtin headList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]])
                                                                                                                                                                        [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]) (delay (error))]))
                                                                                                                                                                    [(builtin equalsData) ash_pc_506 selected_script_cred_1]])
                                                                                                                                                                  [(force (builtin headList)) ash_addr_fields_505]])
                                                                                                                                                                [(force (force (builtin sndPair))) ash_addr_pair_504]])
                                                                                                                                                              [(builtin unConstrData) ash_addr_503]])
                                                                                                                                                            [(force (builtin headList)) voa_cached_toflds_482]])
                                                                                                                                                          [(lam pair_498
                                                                                                                                                            [(lam txfields_492
                                                                                                                                                              [(lam tl_493
                                                                                                                                                                [(lam tl_494
                                                                                                                                                                  [(lam voa_outs_d_483
                                                                                                                                                                    [(lam voa_outs_l_484
                                                                                                                                                                      [(lam voa_out_485
                                                                                                                                                                        [(lam pair_487
                                                                                                                                                                          [(force (force (builtin sndPair))) pair_487])
                                                                                                                                                                          [(builtin unConstrData) voa_out_485]])
                                                                                                                                                                        [(force (builtin headList)) voa_outs_l_484]])
                                                                                                                                                                      [(builtin unListData) voa_outs_d_483]])
                                                                                                                                                                    [(force (builtin headList)) tl_494]])
                                                                                                                                                                  [(force (builtin tailList)) tl_493]])
                                                                                                                                                                [(force (builtin tailList)) txfields_492]])
                                                                                                                                                              [(force (force (builtin sndPair))) pair_498]])
                                                                                                                                                            [(builtin unConstrData) HEAD_TRANSACTION]]]) (delay (error))]))
                                                                                                                                                      [(lam pair_475
                                                                                                                                                        [(lam txfields_469
                                                                                                                                                          [(lam tl_470
                                                                                                                                                            [(lam tl_471
                                                                                                                                                              [(lam cto_outs_d_424
                                                                                                                                                                [(lam cto_outs_l_425
                                                                                                                                                                  [(lam cto_walker_426
                                                                                                                                                                    [cto_walker_426 cto_outs_l_425 (con integer 0)])
                                                                                                                                                                    [(lam f
                                                                                                                                                                      [(lam x
                                                                                                                                                                        [f (lam v
                                                                                                                                                                            [x x v])])
                                                                                                                                                                        (lam x
                                                                                                                                                                          [f (lam v
                                                                                                                                                                              [x x v])])])
                                                                                                                                                                      (lam cto_self_427
                                                                                                                                                                        (lam cto_lst_428
                                                                                                                                                                          (lam cto_acc_429
                                                                                                                                                                            [(lam cto_empty_443
                                                                                                                                                                              (force [(force (builtin ifThenElse)) cto_empty_443 (delay cto_acc_429) (delay [(lam cto_head_432
                                                                                                                                                                                  [(lam pair_464
                                                                                                                                                                                    [(lam cto_toflds_433
                                                                                                                                                                                      [(lam cto_addr_434
                                                                                                                                                                                        [(lam pair_460
                                                                                                                                                                                          [(lam cto_aflds_435
                                                                                                                                                                                            [(lam cto_cred_436
                                                                                                                                                                                              [(lam cto_cpair_437
                                                                                                                                                                                                [(lam cto_ctag_438
                                                                                                                                                                                                  [(lam cto_isscr_444
                                                                                                                                                                                                    (force [(force (builtin ifThenElse)) cto_isscr_444 (delay [(lam cto_cflds_439
                                                                                                                                                                                                        [(lam cto_hash_440
                                                                                                                                                                                                          [(lam cto_hashe_445
                                                                                                                                                                                                            (force [(force (builtin ifThenElse)) cto_hashe_445 (delay [(lam cto_acc1_441
                                                                                                                                                                                                                [(lam cto_tail_442
                                                                                                                                                                                                                  [cto_self_427 cto_tail_442 cto_acc1_441])
                                                                                                                                                                                                                  [(force (builtin tailList)) cto_lst_428]])
                                                                                                                                                                                                                [(builtin addInteger) cto_acc_429 (con integer 1)]]) (delay [(lam cto_tail_442
                                                                                                                                                                                                                [cto_self_427 cto_tail_442 cto_acc_429])
                                                                                                                                                                                                                [(force (builtin tailList)) cto_lst_428]])]))
                                                                                                                                                                                                            [(builtin equalsData) cto_hash_440 HEAD_SCRIPT]])
                                                                                                                                                                                                          [(force (builtin headList)) cto_cflds_439]])
                                                                                                                                                                                                        [(force (force (builtin sndPair))) cto_cpair_437]]) (delay [(lam cto_tail_442
                                                                                                                                                                                                        [cto_self_427 cto_tail_442 cto_acc_429])
                                                                                                                                                                                                        [(force (builtin tailList)) cto_lst_428]])]))
                                                                                                                                                                                                    [(builtin equalsInteger) cto_ctag_438 (con integer 1)]])
                                                                                                                                                                                                  [(force (force (builtin fstPair))) cto_cpair_437]])
                                                                                                                                                                                                [(builtin unConstrData) cto_cred_436]])
                                                                                                                                                                                              [(force (builtin headList)) cto_aflds_435]])
                                                                                                                                                                                            [(force (force (builtin sndPair))) pair_460]])
                                                                                                                                                                                          [(builtin unConstrData) cto_addr_434]])
                                                                                                                                                                                        [(force (builtin headList)) cto_toflds_433]])
                                                                                                                                                                                      [(force (force (builtin sndPair))) pair_464]])
                                                                                                                                                                                    [(builtin unConstrData) cto_head_432]])
                                                                                                                                                                                  [(force (builtin headList)) cto_lst_428]])]))
                                                                                                                                                                              [(force (builtin nullList)) cto_lst_428]])))]])
                                                                                                                                                                  [(builtin unListData) cto_outs_d_424]])
                                                                                                                                                                [(force (builtin headList)) tl_471]])
                                                                                                                                                              [(force (builtin tailList)) tl_470]])
                                                                                                                                                            [(force (builtin tailList)) txfields_469]])
                                                                                                                                                          [(force (force (builtin sndPair))) pair_475]])
                                                                                                                                                        [(builtin unConstrData) HEAD_TRANSACTION]]])
                                                                                                                                                    [(builtin unIData) [(lam link_record_tail_366
                                                                                                                                                        [(lam link_record_tail_367
                                                                                                                                                          [(lam link_record_tail_368
                                                                                                                                                            [(lam link_record_tail_369
                                                                                                                                                              [(lam link_record_tail_370
                                                                                                                                                                [(lam link_record_tail_371
                                                                                                                                                                  [(lam link_record_tail_372
                                                                                                                                                                    [(force (builtin headList)) link_record_tail_372])
                                                                                                                                                                    [(force (builtin tailList)) link_record_tail_371]])
                                                                                                                                                                  [(force (builtin tailList)) link_record_tail_370]])
                                                                                                                                                                [(force (builtin tailList)) link_record_tail_369]])
                                                                                                                                                              [(force (builtin tailList)) link_record_tail_368]])
                                                                                                                                                            [(force (builtin tailList)) link_record_tail_367]])
                                                                                                                                                          [(force (builtin tailList)) link_record_tail_366]])
                                                                                                                                                        [(force (builtin tailList)) link_fields_cached_head_datum_174]]]])
                                                                                                                                                  [(builtin unBData) [(lam link_record_tail_358
                                                                                                                                                      [(lam link_record_tail_359
                                                                                                                                                        [(force (builtin headList)) link_record_tail_359])
                                                                                                                                                        [(force (builtin tailList)) link_record_tail_358]])
                                                                                                                                                      [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]])
                                                                                                                                                [(builtin unIData) [(lam link_record_tail_352
                                                                                                                                                    [(force (builtin headList)) link_record_tail_352])
                                                                                                                                                    [(force (builtin tailList)) link_fields_cached_head_redeemer_179]]]]) (delay (error))]))
                                                                                                                                            [(lam vt_ctx_pair
                                                                                                                                              [(lam vt_ctx_fields
                                                                                                                                                [(lam tl_313
                                                                                                                                                  [(lam tl_314
                                                                                                                                                    [(lam tl_315
                                                                                                                                                      [(lam tl_316
                                                                                                                                                        [(lam tl_317
                                                                                                                                                          [(lam tl_318
                                                                                                                                                            [(lam tl_319
                                                                                                                                                              [(lam vt_vr_data
                                                                                                                                                                [(lam vt_vr_pair
                                                                                                                                                                  [(lam vt_vr_fields
                                                                                                                                                                    [(lam vt_ub_tail
                                                                                                                                                                      [(lam vt_ub_data
                                                                                                                                                                        [(lam vt_ub_pair
                                                                                                                                                                          [(lam vt_ub_fields
                                                                                                                                                                            [(lam vt_ext_data
                                                                                                                                                                              [(lam vt_ext_pair
                                                                                                                                                                                [(lam vt_ext_fields
                                                                                                                                                                                  [(lam vt_val_data
                                                                                                                                                                                    [(builtin unIData) vt_val_data])
                                                                                                                                                                                    [(force (builtin headList)) vt_ext_fields]])
                                                                                                                                                                                  [(force (force (builtin sndPair))) vt_ext_pair]])
                                                                                                                                                                                [(builtin unConstrData) vt_ext_data]])
                                                                                                                                                                              [(force (builtin headList)) vt_ub_fields]])
                                                                                                                                                                            [(force (force (builtin sndPair))) vt_ub_pair]])
                                                                                                                                                                          [(builtin unConstrData) vt_ub_data]])
                                                                                                                                                                        [(force (builtin headList)) vt_ub_tail]])
                                                                                                                                                                      [(force (builtin tailList)) vt_vr_fields]])
                                                                                                                                                                    [(force (force (builtin sndPair))) vt_vr_pair]])
                                                                                                                                                                  [(builtin unConstrData) vt_vr_data]])
                                                                                                                                                                [(force (builtin headList)) tl_319]])
                                                                                                                                                              [(force (builtin tailList)) tl_318]])
                                                                                                                                                            [(force (builtin tailList)) tl_317]])
                                                                                                                                                          [(force (builtin tailList)) tl_316]])
                                                                                                                                                        [(force (builtin tailList)) tl_315]])
                                                                                                                                                      [(force (builtin tailList)) tl_314]])
                                                                                                                                                    [(force (builtin tailList)) tl_313]])
                                                                                                                                                  [(force (builtin tailList)) vt_ctx_fields]])
                                                                                                                                                [(force (force (builtin sndPair))) vt_ctx_pair]])
                                                                                                                                              [(builtin unConstrData) HEAD_TRANSACTION]]])]))]))])) (delay (error))]))
                                                                                                                                  [(lam link_record_pair_180
                                                                                                                                    [(force (force (builtin sndPair))) link_record_pair_180])
                                                                                                                                    [(builtin unConstrData) HEAD_REDEEMER]]])
                                                                                                                                [(lam link_record_pair_175
                                                                                                                                  [(force (force (builtin sndPair))) link_record_pair_175])
                                                                                                                                  [(builtin unConstrData) HEAD_DATUM]]])])) (delay (force [(force (builtin ifThenElse)) [(lam cc_var_573
                                                                                                                                [(lam cc_unwrapped_574
                                                                                                                                  [(builtin equalsInteger) cc_unwrapped_574 (con integer 2)])
                                                                                                                                  [(builtin unIData) cc_var_573]])
                                                                                                                                [(force (builtin headList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_REDEEMER]]]] (delay (force [(force (builtin ifThenElse)) [(lam not_result_389
                                                                                                                                  (force [(force (builtin ifThenElse)) not_result_389 (delay (con bool False)) (delay (con bool True))]))
                                                                                                                                  [(lam cc_var_386
                                                                                                                                    [(lam cc_unwrapped_387
                                                                                                                                      [(builtin equalsInteger) cc_unwrapped_387 (con integer 1)])
                                                                                                                                      [(builtin unIData) cc_var_386]])
                                                                                                                                    [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]]]]] (delay (error)) (delay [(lam WS_NOW
                                                                                                                                  (force [(force (builtin ifThenElse)) [(lam y_419
                                                                                                                                      [(lam y_419_int_422
                                                                                                                                        [(builtin lessThanInteger) y_419_int_422 WS_NOW])
                                                                                                                                        [(builtin unIData) y_419]])
                                                                                                                                      [(force (builtin headList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (builtin tailList)) [(force (force (builtin sndPair))) [(builtin unConstrData) HEAD_DATUM]]]]]]]]]]] (delay (con unit ())) (delay (error))]))
                                                                                                                                  [(lam vf_ctx_pair
                                                                                                                                    [(lam vf_ctx_fields
                                                                                                                                      [(lam tl_401
                                                                                                                                        [(lam tl_402
                                                                                                                                          [(lam tl_403
                                                                                                                                            [(lam tl_404
                                                                                                                                              [(lam tl_405
                                                                                                                                                [(lam tl_406
                                                                                                                                                  [(lam tl_407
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
                                                                                                                                                                        [(builtin unIData) vf_val_data])
                                                                                                                                                                        [(force (builtin headList)) vf_ext_fields]])
                                                                                                                                                                      [(force (force (builtin sndPair))) vf_ext_pair]])
                                                                                                                                                                    [(builtin unConstrData) vf_ext_data]])
                                                                                                                                                                  [(force (builtin headList)) vf_lb_fields]])
                                                                                                                                                                [(force (force (builtin sndPair))) vf_lb_pair]])
                                                                                                                                                              [(builtin unConstrData) vf_lb_data]])
                                                                                                                                                            [(force (builtin headList)) vf_vr_fields]])
                                                                                                                                                          [(force (force (builtin sndPair))) vf_vr_pair]])
                                                                                                                                                        [(builtin unConstrData) vf_vr_data]])
                                                                                                                                                      [(force (builtin headList)) tl_407]])
                                                                                                                                                    [(force (builtin tailList)) tl_406]])
                                                                                                                                                  [(force (builtin tailList)) tl_405]])
                                                                                                                                                [(force (builtin tailList)) tl_404]])
                                                                                                                                              [(force (builtin tailList)) tl_403]])
                                                                                                                                            [(force (builtin tailList)) tl_402]])
                                                                                                                                          [(force (builtin tailList)) tl_401]])
                                                                                                                                        [(force (builtin tailList)) vf_ctx_fields]])
                                                                                                                                      [(force (force (builtin sndPair))) vf_ctx_pair]])
                                                                                                                                    [(builtin unConstrData) HEAD_TRANSACTION]]])])) (delay (error))]))]))])) (delay (error))]))
                                                                                                                      [(force (builtin nullList)) v3_shape_tail_587]])
                                                                                                                    [(force (builtin headList)) v3_md_fields]])
                                                                                                                  [(force (builtin tailList)) v3_md_fields]])
                                                                                                                [(force (force (builtin sndPair))) v3_md_pair]]) (delay (error))]))
                                                                                                            [(builtin equalsInteger) v3_md_tag (con integer 0)]])
                                                                                                          [(force (force (builtin fstPair))) v3_md_pair]])
                                                                                                        [(builtin unConstrData) v3_maybeDatum]]) (delay (error))]))
                                                                                                    [(force (builtin nullList)) v3_shape_tail_598]])
                                                                                                  [(force (builtin headList)) v3_shape_tail_597]])
                                                                                                [(force (builtin tailList)) v3_shape_tail_597]])
                                                                                              [(force (builtin tailList)) v3_si_fields]])
                                                                                            [(force (force (builtin sndPair))) v3_si_pair]]) (delay (error))]))
                                                                                        [(builtin equalsInteger) v3_si_tag (con integer 1)]])
                                                                                      [(force (force (builtin fstPair))) v3_si_pair]])
                                                                                    [(builtin unConstrData) SCRIPT_INFO]]) (delay (error))]))
                                                                                [(force (builtin nullList)) v3_shape_tail_625]])
                                                                              [(force (builtin tailList)) v3_shape_tail_624]])
                                                                            [(force (builtin tailList)) v3_shape_tail_623]])
                                                                          [(force (builtin tailList)) v3_shape_tail_622]])
                                                                        [(force (builtin tailList)) v3_shape_tail_621]])
                                                                      [(force (builtin tailList)) v3_shape_tail_620]])
                                                                    [(force (builtin tailList)) v3_shape_tail_619]])
                                                                  [(force (builtin tailList)) v3_shape_tail_618]])
                                                                [(force (builtin tailList)) v3_shape_tail_617]])
                                                              [(force (builtin tailList)) v3_shape_tail_616]])
                                                            [(force (builtin tailList)) v3_shape_tail_615]])
                                                          [(force (builtin tailList)) v3_shape_tail_614]])
                                                        [(force (builtin tailList)) v3_shape_tail_613]])
                                                      [(force (builtin tailList)) v3_shape_tail_612]])
                                                    [(force (builtin tailList)) v3_shape_tail_611]])
                                                  [(force (builtin tailList)) v3_shape_tail_610]])
                                                [(force (builtin tailList)) v3_txinfo_fields]])
                                              [(force (force (builtin sndPair))) v3_txinfo_pair]]) (delay (error))]))
                                          [(builtin equalsInteger) v3_txinfo_tag (con integer 0)]])
                                        [(force (force (builtin fstPair))) v3_txinfo_pair]])
                                      [(builtin unConstrData) HEAD_TRANSACTION]]) (delay (error))]))
                                  [(force (builtin nullList)) v3_shape_tail_651]])
                                [(force (builtin headList)) v3_shape_tail_650]])
                              [(force (builtin tailList)) v3_shape_tail_650]])
                            [(force (builtin headList)) v3_shape_tail_649]])
                          [(force (builtin tailList)) v3_shape_tail_649]])
                        [(force (builtin headList)) v3_ctx_fields]])
                      [(force (builtin tailList)) v3_ctx_fields]])
                    [(force (force (builtin sndPair))) v3_ctx_pair]]) (delay (error))]))
                [(builtin equalsInteger) v3_ctx_tag (con integer 0)]])
              [(force (force (builtin fstPair))) v3_ctx_pair]])
            [(builtin unConstrData) ctx]])
          [(builtin constrData) (con integer 1) script_cred_fields_667]])
        [(force (builtin mkCons)) HEAD_SCRIPT script_cred_nil_666]])
      [(builtin mkNilData) (con unit ())]])
    [(builtin bData) (con bytestring #abababababababababababababababababababababcafeeeeeeeeeee)]]))