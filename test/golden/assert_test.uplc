(program 1.1.0
[(lam f_ifThenElse_5531
   [(lam f_headList_5532
      [(lam f_tailList_5533
         [(lam f_nullList_5534
            [(lam f_fstPair_5535
               [(lam f_sndPair_5536
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5531
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5416 (con integer 0))
                            (lam choose_data_case_5415 (con integer 1))
                            (lam choose_data_case_5414 (con integer 2))
                            (lam choose_data_case_5413 (con integer 3))
                            (lam choose_data_case_5412 (con integer 4))
                            (lam choose_data_case_5411 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5419
                             (force
                               [f_ifThenElse_5531
                                 [(builtin equalsInteger)
                                   [f_fstPair_5535 v3_ctx_pair_5419]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5422
                                      (force
                                        [f_ifThenElse_5531
                                          [f_nullList_5534 v3_ctx_fields_5422]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_149_5424
                                               [(lam D_TRANSACTION_5425
                                                  (force
                                                    [f_ifThenElse_5531
                                                      [f_nullList_5534
                                                        v3_shape_tail_149_5424]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_151_5427
                                                           [(lam D_REDEEMER_5428
                                                              (force
                                                                [f_ifThenElse_5531
                                                                  [f_nullList_5534
                                                                    v3_shape_tail_151_5427]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_153_5430
                                                                    [(lam SCRIPT_INFO_5431
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_153_5430]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5425
                                                                    (lam choose_data_case_5438
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5437
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5436
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5435
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5434
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5433
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5441
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5535
                                                                    v3_txinfo_pair_5441]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5444
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_txinfo_fields_5444]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_5446
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_74_5446]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_5448
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_76_5448]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_5450
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_78_5450]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5452
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_80_5452]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5454
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_82_5454]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5456
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_84_5456]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5458
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_86_5458]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5460
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_88_5460]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5462
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_90_5462]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5464
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_92_5464]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5466
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_94_5466]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5468
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_96_5468]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5470
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_98_5470]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_5472
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_100_5472]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_5474
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_102_5474]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_102_5474]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5431
                                                                    (lam choose_data_case_5483
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5482
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5481
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5480
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5479
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5478
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5486
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5535
                                                                    v3_si_pair_5486]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5489
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_si_fields_5489]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_5491
                                                                    [(lam CURRENT_SPENDING_UTXO_5492
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_53_5491]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_5494
                                                                    [(lam v3_maybeDatum_5495
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_55_5494]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5495
                                                                    (lam choose_data_case_5502
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5501
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5500
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5499
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5498
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5497
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5505
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5535
                                                                    v3_md_pair_5505]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5508
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_md_fields_5508]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_37_5510
                                                                    [(lam D_DATUM_5511
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [f_nullList_5534
                                                                    v3_shape_tail_37_5510]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5531
                                                                    [(builtin equalsData)
                                                                    [f_headList_5532
                                                                    [f_sndPair_5536
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5532
                                                                    [f_tailList_5533
                                                                    [f_tailList_5533
                                                                    [f_sndPair_5536
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5532
                                                                    [(builtin unListData)
                                                                    [f_headList_5532
                                                                    [f_tailList_5533
                                                                    [f_tailList_5533
                                                                    [f_sndPair_5536
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5425]]]]]]]]]]]]]]]
                                                                    [(builtin bData)
                                                                    (con bytestring #6f6b)]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5532
                                                                    v3_md_fields_5508]])
                                                                    [f_tailList_5533
                                                                    v3_md_fields_5508]])]))
                                                                    [f_sndPair_5536
                                                                    v3_md_pair_5505]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5495]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5532
                                                                    v3_shape_tail_53_5491]])
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_53_5491]])]))
                                                                    [f_headList_5532
                                                                    v3_si_fields_5489]])
                                                                    [f_tailList_5533
                                                                    v3_si_fields_5489]])]))
                                                                    [f_sndPair_5536
                                                                    v3_si_pair_5486]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5431]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_100_5472]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_98_5470]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_96_5468]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_94_5466]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_92_5464]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_90_5462]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_88_5460]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_86_5458]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_84_5456]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_82_5454]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_80_5452]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_78_5450]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_76_5448]])]))
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_74_5446]])]))
                                                                    [f_tailList_5533
                                                                    v3_txinfo_fields_5444]])]))
                                                                    [f_sndPair_5536
                                                                    v3_txinfo_pair_5441]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5425]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5532
                                                                    v3_shape_tail_151_5427]])
                                                                    [f_tailList_5533
                                                                    v3_shape_tail_151_5427]])]))
                                                             [f_headList_5532
                                                               v3_shape_tail_149_5424]])
                                                          [f_tailList_5533
                                                            v3_shape_tail_149_5424]])]))
                                                 [f_headList_5532
                                                   v3_ctx_fields_5422]])
                                              [f_tailList_5533
                                                v3_ctx_fields_5422]])]))
                                     [f_sndPair_5536 v3_ctx_pair_5419]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])