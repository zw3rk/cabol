(program 1.1.0
[(lam f_ifThenElse_4497
   [(lam f_headList_4498
      [(lam f_tailList_4499
         [(lam f_nullList_4500
            [(lam f_fstPair_4501
               [(lam f_sndPair_4502
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4497
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4394 (con integer 0))
                            (lam choose_data_case_4393 (con integer 1))
                            (lam choose_data_case_4392 (con integer 2))
                            (lam choose_data_case_4391 (con integer 3))
                            (lam choose_data_case_4390 (con integer 4))
                            (lam choose_data_case_4389 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4397
                             (force
                               [f_ifThenElse_4497
                                 [(builtin equalsInteger)
                                   [f_fstPair_4501 v3_ctx_pair_4397]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4400
                                      (force
                                        [f_ifThenElse_4497
                                          [f_nullList_4500 v3_ctx_fields_4400]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_126_4402
                                               [(lam D_TRANSACTION_4403
                                                  (force
                                                    [f_ifThenElse_4497
                                                      [f_nullList_4500
                                                        v3_shape_tail_126_4402]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_128_4405
                                                           [(lam D_REDEEMER_4406
                                                              (force
                                                                [f_ifThenElse_4497
                                                                  [f_nullList_4500
                                                                    v3_shape_tail_128_4405]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_130_4408
                                                                    [(lam SCRIPT_INFO_4409
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_130_4408]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4403
                                                                    (lam choose_data_case_4416
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4415
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4414
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4413
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4412
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4411
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4419
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4501
                                                                    v3_txinfo_pair_4419]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4422
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_txinfo_fields_4422]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4424
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_51_4424]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4426
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_53_4426]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4428
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_55_4428]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4430
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_57_4430]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4432
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_59_4432]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4434
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_61_4434]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4436
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_63_4436]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4438
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_65_4438]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4440
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_67_4440]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4442
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_69_4442]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4444
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_71_4444]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4446
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_73_4446]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4448
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_75_4448]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4450
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_77_4450]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_4452
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_79_4452]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_79_4452]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4409
                                                                    (lam choose_data_case_4461
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4460
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4459
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4458
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4457
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4456
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4464
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4501
                                                                    v3_si_pair_4464]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4467
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_si_fields_4467]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_30_4469
                                                                    [(lam CURRENT_SPENDING_UTXO_4470
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_30_4469]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_32_4472
                                                                    [(lam v3_maybeDatum_4473
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_32_4472]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4473
                                                                    (lam choose_data_case_4480
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4479
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4478
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4477
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4476
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4475
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4483
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4501
                                                                    v3_md_pair_4483]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4486
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_md_fields_4486]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_14_4488
                                                                    [(lam D_DATUM_4489
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [f_nullList_4500
                                                                    v3_shape_tail_14_4488]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_4498
                                                                    [f_sndPair_4502
                                                                    [(builtin unConstrData)
                                                                    D_DATUM_4489]]]]
                                                                    (con bytestring #000643b0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4497
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #000de140)]
                                                                    (con bytestring #e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4498
                                                                    v3_md_fields_4486]])
                                                                    [f_tailList_4499
                                                                    v3_md_fields_4486]])]))
                                                                    [f_sndPair_4502
                                                                    v3_md_pair_4483]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4473]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4498
                                                                    v3_shape_tail_30_4469]])
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_30_4469]])]))
                                                                    [f_headList_4498
                                                                    v3_si_fields_4467]])
                                                                    [f_tailList_4499
                                                                    v3_si_fields_4467]])]))
                                                                    [f_sndPair_4502
                                                                    v3_si_pair_4464]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4409]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_77_4450]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_75_4448]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_73_4446]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_71_4444]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_69_4442]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_67_4440]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_65_4438]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_63_4436]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_61_4434]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_59_4432]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_57_4430]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_55_4428]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_53_4426]])]))
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_51_4424]])]))
                                                                    [f_tailList_4499
                                                                    v3_txinfo_fields_4422]])]))
                                                                    [f_sndPair_4502
                                                                    v3_txinfo_pair_4419]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4403]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4498
                                                                    v3_shape_tail_128_4405]])
                                                                    [f_tailList_4499
                                                                    v3_shape_tail_128_4405]])]))
                                                             [f_headList_4498
                                                               v3_shape_tail_126_4402]])
                                                          [f_tailList_4499
                                                            v3_shape_tail_126_4402]])]))
                                                 [f_headList_4498
                                                   v3_ctx_fields_4400]])
                                              [f_tailList_4499
                                                v3_ctx_fields_4400]])]))
                                     [f_sndPair_4502 v3_ctx_pair_4397]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])