(program 1.1.0
[(lam f_ifThenElse_31711
   [(lam f_headList_31712
      [(lam f_tailList_31713
         [(lam f_nullList_31714
            [(lam f_chooseData_31715
               [(lam f_fstPair_31716
                  [(lam f_sndPair_31717
                     (lam ctx_0
                       (force
                         [f_ifThenElse_31711
                           [(builtin equalsInteger)
                             [f_chooseData_31715
                               ctx_0
                               (lam choose_data_case_31341 (con integer 0))
                               (lam choose_data_case_31340 (con integer 1))
                               (lam choose_data_case_31339 (con integer 2))
                               (lam choose_data_case_31338 (con integer 3))
                               (lam choose_data_case_31337 (con integer 4))
                               (lam choose_data_case_31336 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_31344
                                (force
                                  [f_ifThenElse_31711
                                    [(builtin equalsInteger)
                                      [f_fstPair_31716 v3_ctx_pair_31344]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_31347
                                         (force
                                           [f_ifThenElse_31711
                                             [f_nullList_31714
                                               v3_ctx_fields_31347]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_479_31349
                                                  [(lam VOTE_TRANSACTION_31350
                                                     (force
                                                       [f_ifThenElse_31711
                                                         [f_nullList_31714
                                                           v3_shape_tail_479_31349]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_481_31352
                                                              [(lam VOTE_REDEEMER_31353
                                                                 (force
                                                                   [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_481_31352]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_483_31355
                                                                    [(lam SCRIPT_INFO_31356
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_483_31355]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [f_chooseData_31715
                                                                    VOTE_TRANSACTION_31350
                                                                    (lam choose_data_case_31363
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31362
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31361
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31360
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31359
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31358
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_31366
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31716
                                                                    v3_txinfo_pair_31366]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_31369
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_txinfo_fields_31369]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_404_31371
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_404_31371]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_406_31373
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_406_31373]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_408_31375
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_408_31375]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_410_31377
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_410_31377]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_412_31379
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_412_31379]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_414_31381
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_414_31381]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_416_31383
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_416_31383]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_418_31385
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_418_31385]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_420_31387
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_420_31387]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_422_31389
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_422_31389]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_424_31391
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_424_31391]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_426_31393
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_426_31393]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_428_31395
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_428_31395]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_430_31397
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_430_31397]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_432_31399
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_432_31399]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_432_31399]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [f_chooseData_31715
                                                                    SCRIPT_INFO_31356
                                                                    (lam choose_data_case_31408
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31407
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31406
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31405
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31404
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31403
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_31411
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31716
                                                                    v3_si_pair_31411]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_31414
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_si_fields_31414]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_383_31416
                                                                    [(lam CURRENT_SPENDING_UTXO_31417
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_383_31416]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_385_31419
                                                                    [(lam v3_maybeDatum_31420
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_385_31419]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [f_chooseData_31715
                                                                    v3_maybeDatum_31420
                                                                    (lam choose_data_case_31427
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31426
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31425
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31424
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31423
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31422
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_31430
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31716
                                                                    v3_md_pair_31430]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_31433
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_md_fields_31433]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_367_31435
                                                                    [(lam PROPOSAL_DATUM_31436
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    v3_shape_tail_367_31435]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER_31353]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam link_fields_cached_proposal_datum_203_31628
                                                                    [(lam sig_expected_212_31630
                                                                    [(lam sig_list_31642
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_list_31642]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_list_31642]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_220_31646
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_220_31646]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_220_31646]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_228_31650
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_228_31650]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_228_31650]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_236_31654
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_236_31654]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_236_31654]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_244_31658
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_244_31658]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_244_31658]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_252_31662
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_252_31662]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_252_31662]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_260_31666
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_260_31666]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_260_31666]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_268_31670
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_268_31670]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_268_31670]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_276_31674
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_276_31674]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_276_31674]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam sig_bound_rest_284_31678
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    sig_bound_rest_284_31678]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsData)
                                                                    sig_expected_212_31630
                                                                    [f_headList_31712
                                                                    sig_bound_rest_284_31678]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    (con bool False))]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_276_31674]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_268_31670]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_260_31666]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_252_31662]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_244_31658]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_236_31654]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_228_31650]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_bound_rest_220_31646]])]))]))
                                                                    [f_tailList_31713
                                                                    sig_list_31642]])]))])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_203_31628]]]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_203_31628]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_203_31628]]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unListData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_TRANSACTION_31350]]]]]]]]]]]]])
                                                                    [f_headList_31712
                                                                    link_fields_cached_proposal_datum_203_31628]])
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM_31436]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER_31353]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM_31436]]]]]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam time_ub_fields_31591
                                                                    [(lam time_range_end_31596
                                                                    [(lam time_ub_cl_data_31598
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_chooseData_31715
                                                                    time_ub_cl_data_31598
                                                                    (lam choose_data_case_31604
                                                                    (con bool True))
                                                                    (lam choose_data_case_31603
                                                                    (con bool False))
                                                                    (lam choose_data_case_31602
                                                                    (con bool False))
                                                                    (lam choose_data_case_31601
                                                                    (con bool False))
                                                                    (lam choose_data_case_31600
                                                                    (con bool False))
                                                                    (lam choose_data_case_31599
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_ub_cl_pair_31606
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    [f_sndPair_31717
                                                                    time_ub_cl_pair_31606]]
                                                                    (delay
                                                                    [(lam time_ub_cl_tag_31607
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    time_ub_cl_tag_31607
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end_31596
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM_31436]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    time_ub_cl_tag_31607
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin subtractInteger)
                                                                    time_range_end_31596
                                                                    (con integer 1)]
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM_31436]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_31716
                                                                    time_ub_cl_pair_31606]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_ub_cl_data_31598]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    time_ub_fields_31591]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31712
                                                                    time_ub_fields_31591]]]]]])
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_TRANSACTION_31350]]]]]]]]]]]]]]]]])]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER_31353]]]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM_31436]]]]]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam link_fields_cached_proposal_datum_7_31440
                                                                    [(lam time_lb_fields_31455
                                                                    [(lam time_range_start_31460
                                                                    [(lam time_lb_cl_data_31462
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_chooseData_31715
                                                                    time_lb_cl_data_31462
                                                                    (lam choose_data_case_31468
                                                                    (con bool True))
                                                                    (lam choose_data_case_31467
                                                                    (con bool False))
                                                                    (lam choose_data_case_31466
                                                                    (con bool False))
                                                                    (lam choose_data_case_31465
                                                                    (con bool False))
                                                                    (lam choose_data_case_31464
                                                                    (con bool False))
                                                                    (lam choose_data_case_31463
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_lb_cl_pair_31470
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [f_nullList_31714
                                                                    [f_sndPair_31717
                                                                    time_lb_cl_pair_31470]]
                                                                    (delay
                                                                    [(lam time_lb_cl_tag_31471
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_31471
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]
                                                                    time_range_start_31460]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER_31353]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER_31353]]]]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_31471
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]
                                                                    [(builtin addInteger)
                                                                    time_range_start_31460
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    link_fields_cached_proposal_datum_7_31440]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER_31353]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31711
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_REDEEMER_31353]]]]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_31716
                                                                    time_lb_cl_pair_31470]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_lb_cl_data_31462]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    time_lb_fields_31455]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_31712
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31712
                                                                    time_lb_fields_31455]]]]]])
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31712
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31712
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_tailList_31713
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    VOTE_TRANSACTION_31350]]]]]]]]]]]]]]]])
                                                                    [f_sndPair_31717
                                                                    [(builtin unConstrData)
                                                                    PROPOSAL_DATUM_31436]]])]))
                                                                    (delay
                                                                    (error))]))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31712
                                                                    v3_md_fields_31433]])
                                                                    [f_tailList_31713
                                                                    v3_md_fields_31433]])]))
                                                                    [f_sndPair_31717
                                                                    v3_md_pair_31430]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_31420]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31712
                                                                    v3_shape_tail_383_31416]])
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_383_31416]])]))
                                                                    [f_headList_31712
                                                                    v3_si_fields_31414]])
                                                                    [f_tailList_31713
                                                                    v3_si_fields_31414]])]))
                                                                    [f_sndPair_31717
                                                                    v3_si_pair_31411]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_31356]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_430_31397]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_428_31395]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_426_31393]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_424_31391]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_422_31389]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_420_31387]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_418_31385]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_416_31383]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_414_31381]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_412_31379]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_410_31377]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_408_31375]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_406_31373]])]))
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_404_31371]])]))
                                                                    [f_tailList_31713
                                                                    v3_txinfo_fields_31369]])]))
                                                                    [f_sndPair_31717
                                                                    v3_txinfo_pair_31366]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    VOTE_TRANSACTION_31350]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31712
                                                                    v3_shape_tail_481_31352]])
                                                                    [f_tailList_31713
                                                                    v3_shape_tail_481_31352]])]))
                                                                [f_headList_31712
                                                                  v3_shape_tail_479_31349]])
                                                             [f_tailList_31713
                                                               v3_shape_tail_479_31349]])]))
                                                    [f_headList_31712
                                                      v3_ctx_fields_31347]])
                                                 [f_tailList_31713
                                                   v3_ctx_fields_31347]])]))
                                        [f_sndPair_31717 v3_ctx_pair_31344]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (force (force (builtin sndPair)))])
                 (force (force (builtin fstPair)))])
              (force (builtin chooseData))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])