(program 1.1.0
[(lam f_ifThenElse_4513
   [(lam f_headList_4514
      [(lam f_tailList_4515
         [(lam f_nullList_4516
            [(lam f_fstPair_4517
               [(lam f_sndPair_4518
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4513
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4410 (con integer 0))
                            (lam choose_data_case_4409 (con integer 1))
                            (lam choose_data_case_4408 (con integer 2))
                            (lam choose_data_case_4407 (con integer 3))
                            (lam choose_data_case_4406 (con integer 4))
                            (lam choose_data_case_4405 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4413
                             (force
                               [f_ifThenElse_4513
                                 [(builtin equalsInteger)
                                   [f_fstPair_4517 v3_ctx_pair_4413]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4416
                                      (force
                                        [f_ifThenElse_4513
                                          [f_nullList_4516 v3_ctx_fields_4416]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_131_4418
                                               [(lam D_TRANSACTION_4419
                                                  (force
                                                    [f_ifThenElse_4513
                                                      [f_nullList_4516
                                                        v3_shape_tail_131_4418]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_133_4421
                                                           [(lam D_REDEEMER_4422
                                                              (force
                                                                [f_ifThenElse_4513
                                                                  [f_nullList_4516
                                                                    v3_shape_tail_133_4421]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_135_4424
                                                                    [(lam SCRIPT_INFO_4425
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_135_4424]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4419
                                                                    (lam choose_data_case_4432
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4431
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4430
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4429
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4428
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4427
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4435
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4517
                                                                    v3_txinfo_pair_4435]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4438
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_txinfo_fields_4438]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_56_4440
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_56_4440]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_58_4442
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_58_4442]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_60_4444
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_60_4444]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_62_4446
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_62_4446]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_64_4448
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_64_4448]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_66_4450
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_66_4450]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_68_4452
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_68_4452]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_4454
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_70_4454]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_4456
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_72_4456]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_4458
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_74_4458]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_4460
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_76_4460]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_4462
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_78_4462]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_4464
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_80_4464]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_4466
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_82_4466]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_4468
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_84_4468]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_84_4468]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4425
                                                                    (lam choose_data_case_4477
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4476
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4475
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4474
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4473
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4472
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4480
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4517
                                                                    v3_si_pair_4480]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4483
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_si_fields_4483]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_35_4485
                                                                    [(lam CURRENT_SPENDING_UTXO_4486
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_35_4485]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_37_4488
                                                                    [(lam v3_maybeDatum_4489
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_37_4488]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4489
                                                                    (lam choose_data_case_4496
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4495
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4494
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4493
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4492
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4491
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4499
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4517
                                                                    v3_md_pair_4499]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4502
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_md_fields_4502]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_19_4504
                                                                    [(lam D_DATUM_4505
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [f_nullList_4516
                                                                    v3_shape_tail_19_4504]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4513
                                                                    [(builtin equalsData)
                                                                    [f_headList_4514
                                                                    [(builtin unListData)
                                                                    [f_headList_4514
                                                                    [f_tailList_4515
                                                                    [f_tailList_4515
                                                                    v3_txinfo_fields_4438]]]]]
                                                                    D_REDEEMER_4422]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4514
                                                                    v3_md_fields_4502]])
                                                                    [f_tailList_4515
                                                                    v3_md_fields_4502]])]))
                                                                    [f_sndPair_4518
                                                                    v3_md_pair_4499]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4489]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4514
                                                                    v3_shape_tail_35_4485]])
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_35_4485]])]))
                                                                    [f_headList_4514
                                                                    v3_si_fields_4483]])
                                                                    [f_tailList_4515
                                                                    v3_si_fields_4483]])]))
                                                                    [f_sndPair_4518
                                                                    v3_si_pair_4480]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4425]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_82_4466]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_80_4464]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_78_4462]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_76_4460]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_74_4458]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_72_4456]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_70_4454]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_68_4452]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_66_4450]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_64_4448]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_62_4446]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_60_4444]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_58_4442]])]))
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_56_4440]])]))
                                                                    [f_tailList_4515
                                                                    v3_txinfo_fields_4438]])]))
                                                                    [f_sndPair_4518
                                                                    v3_txinfo_pair_4435]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4419]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4514
                                                                    v3_shape_tail_133_4421]])
                                                                    [f_tailList_4515
                                                                    v3_shape_tail_133_4421]])]))
                                                             [f_headList_4514
                                                               v3_shape_tail_131_4418]])
                                                          [f_tailList_4515
                                                            v3_shape_tail_131_4418]])]))
                                                 [f_headList_4514
                                                   v3_ctx_fields_4416]])
                                              [f_tailList_4515
                                                v3_ctx_fields_4416]])]))
                                     [f_sndPair_4518 v3_ctx_pair_4413]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])