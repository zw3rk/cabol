(program 1.1.0
[(lam f_ifThenElse_4635
   [(lam f_headList_4636
      [(lam f_tailList_4637
         [(lam f_nullList_4638
            [(lam f_fstPair_4639
               [(lam f_sndPair_4640
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4635
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4531 (con integer 0))
                            (lam choose_data_case_4530 (con integer 1))
                            (lam choose_data_case_4529 (con integer 2))
                            (lam choose_data_case_4528 (con integer 3))
                            (lam choose_data_case_4527 (con integer 4))
                            (lam choose_data_case_4526 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4534
                             (force
                               [f_ifThenElse_4635
                                 [(builtin equalsInteger)
                                   [f_fstPair_4639 v3_ctx_pair_4534]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4537
                                      (force
                                        [f_ifThenElse_4635
                                          [f_nullList_4638 v3_ctx_fields_4537]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_149_4539
                                               [(lam D_TRANSACTION_4540
                                                  (force
                                                    [f_ifThenElse_4635
                                                      [f_nullList_4638
                                                        v3_shape_tail_149_4539]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_151_4542
                                                           [(lam D_REDEEMER_4543
                                                              (force
                                                                [f_ifThenElse_4635
                                                                  [f_nullList_4638
                                                                    v3_shape_tail_151_4542]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_153_4545
                                                                    [(lam SCRIPT_INFO_4546
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_153_4545]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4540
                                                                    (lam choose_data_case_4553
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4552
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4551
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4550
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4549
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4548
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4556
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4639
                                                                    v3_txinfo_pair_4556]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4559
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_txinfo_fields_4559]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_4561
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_74_4561]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_4563
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_76_4563]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_4565
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_78_4565]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_4567
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_80_4567]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_4569
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_82_4569]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_4571
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_84_4571]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_4573
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_86_4573]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_4575
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_88_4575]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_4577
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_90_4577]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_4579
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_92_4579]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_4581
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_94_4581]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_4583
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_96_4583]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_4585
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_98_4585]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_4587
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_100_4587]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_4589
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_102_4589]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_102_4589]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4546
                                                                    (lam choose_data_case_4598
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4597
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4596
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4595
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4594
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4593
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4601
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4639
                                                                    v3_si_pair_4601]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4604
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_si_fields_4604]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_4606
                                                                    [(lam CURRENT_SPENDING_UTXO_4607
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_53_4606]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_4609
                                                                    [(lam v3_maybeDatum_4610
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_55_4609]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4610
                                                                    (lam choose_data_case_4617
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4616
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4615
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4614
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4613
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4612
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4620
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4639
                                                                    v3_md_pair_4620]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4623
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_md_fields_4623]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_37_4625
                                                                    [(lam D_DATUM_4626
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [f_nullList_4638
                                                                    v3_shape_tail_37_4625]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4635
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_4636
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 42)]
                                                                    [f_tailList_4637
                                                                    [(lam wsl_elem_2_17
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_17
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_17
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    wsl_elem_2_17
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]])
                                                                    [(builtin iData)
                                                                    (con integer 0)]]]]]]
                                                                    (con integer 42)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4636
                                                                    v3_md_fields_4623]])
                                                                    [f_tailList_4637
                                                                    v3_md_fields_4623]])]))
                                                                    [f_sndPair_4640
                                                                    v3_md_pair_4620]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4610]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4636
                                                                    v3_shape_tail_53_4606]])
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_53_4606]])]))
                                                                    [f_headList_4636
                                                                    v3_si_fields_4604]])
                                                                    [f_tailList_4637
                                                                    v3_si_fields_4604]])]))
                                                                    [f_sndPair_4640
                                                                    v3_si_pair_4601]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4546]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_100_4587]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_98_4585]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_96_4583]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_94_4581]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_92_4579]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_90_4577]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_88_4575]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_86_4573]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_84_4571]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_82_4569]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_80_4567]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_78_4565]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_76_4563]])]))
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_74_4561]])]))
                                                                    [f_tailList_4637
                                                                    v3_txinfo_fields_4559]])]))
                                                                    [f_sndPair_4640
                                                                    v3_txinfo_pair_4556]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4540]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4636
                                                                    v3_shape_tail_151_4542]])
                                                                    [f_tailList_4637
                                                                    v3_shape_tail_151_4542]])]))
                                                             [f_headList_4636
                                                               v3_shape_tail_149_4539]])
                                                          [f_tailList_4637
                                                            v3_shape_tail_149_4539]])]))
                                                 [f_headList_4636
                                                   v3_ctx_fields_4537]])
                                              [f_tailList_4637
                                                v3_ctx_fields_4537]])]))
                                     [f_sndPair_4640 v3_ctx_pair_4534]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])