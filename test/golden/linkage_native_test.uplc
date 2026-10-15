(program 1.1.0
[(lam f_ifThenElse_4498
   [(lam f_headList_4499
      [(lam f_tailList_4500
         [(lam f_nullList_4501
            [(lam f_fstPair_4502
               [(lam f_sndPair_4503
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4498
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4395 (con integer 0))
                            (lam choose_data_case_4394 (con integer 1))
                            (lam choose_data_case_4393 (con integer 2))
                            (lam choose_data_case_4392 (con integer 3))
                            (lam choose_data_case_4391 (con integer 4))
                            (lam choose_data_case_4390 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4398
                             (force
                               [f_ifThenElse_4498
                                 [(builtin equalsInteger)
                                   [f_fstPair_4502 v3_ctx_pair_4398]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4401
                                      (force
                                        [f_ifThenElse_4498
                                          [f_nullList_4501 v3_ctx_fields_4401]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_124_4403
                                               [(lam D_TRANSACTION_4404
                                                  (force
                                                    [f_ifThenElse_4498
                                                      [f_nullList_4501
                                                        v3_shape_tail_124_4403]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_126_4406
                                                           [(lam D_REDEEMER_4407
                                                              (force
                                                                [f_ifThenElse_4498
                                                                  [f_nullList_4501
                                                                    v3_shape_tail_126_4406]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_128_4409
                                                                    [(lam SCRIPT_INFO_4410
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_128_4409]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4404
                                                                    (lam choose_data_case_4417
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4416
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4415
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4414
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4413
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4412
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4420
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4502
                                                                    v3_txinfo_pair_4420]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4423
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_txinfo_fields_4423]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_49_4425
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_49_4425]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_4427
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_51_4427]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4429
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_53_4429]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4431
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_55_4431]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4433
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_57_4433]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4435
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_59_4435]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4437
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_61_4437]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4439
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_63_4439]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4441
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_65_4441]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4443
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_67_4443]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4445
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_69_4445]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4447
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_71_4447]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4449
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_73_4449]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4451
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_75_4451]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4453
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_77_4453]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_77_4453]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4410
                                                                    (lam choose_data_case_4462
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4461
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4460
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4459
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4458
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4457
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4465
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4502
                                                                    v3_si_pair_4465]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4468
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_si_fields_4468]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_28_4470
                                                                    [(lam CURRENT_SPENDING_UTXO_4471
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_28_4470]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_30_4473
                                                                    [(lam v3_maybeDatum_4474
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_30_4473]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4474
                                                                    (lam choose_data_case_4481
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4480
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4479
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4478
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4477
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4476
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4484
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4502
                                                                    v3_md_pair_4484]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4487
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_md_fields_4487]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_12_4489
                                                                    [(lam D_DATUM_4490
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [f_nullList_4501
                                                                    v3_shape_tail_12_4489]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4498
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha2_256)
                                                                    [(builtin unBData)
                                                                    [f_headList_4499
                                                                    [f_sndPair_4503
                                                                    [(builtin unConstrData)
                                                                    D_REDEEMER_4407]]]]]
                                                                    [(builtin unBData)
                                                                    [f_headList_4499
                                                                    [f_sndPair_4503
                                                                    [(builtin unConstrData)
                                                                    D_DATUM_4490]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4499
                                                                    v3_md_fields_4487]])
                                                                    [f_tailList_4500
                                                                    v3_md_fields_4487]])]))
                                                                    [f_sndPair_4503
                                                                    v3_md_pair_4484]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4474]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4499
                                                                    v3_shape_tail_28_4470]])
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_28_4470]])]))
                                                                    [f_headList_4499
                                                                    v3_si_fields_4468]])
                                                                    [f_tailList_4500
                                                                    v3_si_fields_4468]])]))
                                                                    [f_sndPair_4503
                                                                    v3_si_pair_4465]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4410]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_75_4451]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_73_4449]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_71_4447]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_69_4445]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_67_4443]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_65_4441]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_63_4439]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_61_4437]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_59_4435]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_57_4433]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_55_4431]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_53_4429]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_51_4427]])]))
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_49_4425]])]))
                                                                    [f_tailList_4500
                                                                    v3_txinfo_fields_4423]])]))
                                                                    [f_sndPair_4503
                                                                    v3_txinfo_pair_4420]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4404]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4499
                                                                    v3_shape_tail_126_4406]])
                                                                    [f_tailList_4500
                                                                    v3_shape_tail_126_4406]])]))
                                                             [f_headList_4499
                                                               v3_shape_tail_124_4403]])
                                                          [f_tailList_4500
                                                            v3_shape_tail_124_4403]])]))
                                                 [f_headList_4499
                                                   v3_ctx_fields_4401]])
                                              [f_tailList_4500
                                                v3_ctx_fields_4401]])]))
                                     [f_sndPair_4503 v3_ctx_pair_4398]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])