(program 1.1.0
[(lam f_ifThenElse_4686
   [(lam f_headList_4687
      [(lam f_tailList_4688
         [(lam f_nullList_4689
            [(lam f_fstPair_4690
               [(lam f_sndPair_4691
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4686
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4581 (con integer 0))
                            (lam choose_data_case_4580 (con integer 1))
                            (lam choose_data_case_4579 (con integer 2))
                            (lam choose_data_case_4578 (con integer 3))
                            (lam choose_data_case_4577 (con integer 4))
                            (lam choose_data_case_4576 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4584
                             (force
                               [f_ifThenElse_4686
                                 [(builtin equalsInteger)
                                   [f_fstPair_4690 v3_ctx_pair_4584]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4587
                                      (force
                                        [f_ifThenElse_4686
                                          [f_nullList_4689 v3_ctx_fields_4587]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_131_4589
                                               [(lam D_TRANSACTION_4590
                                                  (force
                                                    [f_ifThenElse_4686
                                                      [f_nullList_4689
                                                        v3_shape_tail_131_4589]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_133_4592
                                                           [(lam D_REDEEMER_4593
                                                              (force
                                                                [f_ifThenElse_4686
                                                                  [f_nullList_4689
                                                                    v3_shape_tail_133_4592]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_135_4595
                                                                    [(lam SCRIPT_INFO_4596
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_135_4595]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4590
                                                                    (lam choose_data_case_4603
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4602
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4601
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4600
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4599
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4598
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4606
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4690
                                                                    v3_txinfo_pair_4606]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4609
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_txinfo_fields_4609]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_56_4611
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_56_4611]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_58_4613
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_58_4613]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_60_4615
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_60_4615]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_62_4617
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_62_4617]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_64_4619
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_64_4619]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_66_4621
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_66_4621]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_68_4623
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_68_4623]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_4625
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_70_4625]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_4627
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_72_4627]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_4629
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_74_4629]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_4631
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_76_4631]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_4633
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_78_4633]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_4635
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_80_4635]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_4637
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_82_4637]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_4639
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_84_4639]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_84_4639]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4596
                                                                    (lam choose_data_case_4648
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4647
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4646
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4645
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4644
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4643
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4651
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4690
                                                                    v3_si_pair_4651]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4654
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_si_fields_4654]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_35_4656
                                                                    [(lam CURRENT_SPENDING_UTXO_4657
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_35_4656]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_37_4659
                                                                    [(lam v3_maybeDatum_4660
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_37_4659]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4660
                                                                    (lam choose_data_case_4667
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4666
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4665
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4664
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4663
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4662
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4670
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4690
                                                                    v3_md_pair_4670]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4673
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_md_fields_4673]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_19_4675
                                                                    [(lam D_DATUM_4676
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [f_nullList_4689
                                                                    v3_shape_tail_19_4675]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4686
                                                                    [(builtin equalsData)
                                                                    [f_headList_4687
                                                                    [(builtin unListData)
                                                                    [f_headList_4687
                                                                    [f_tailList_4688
                                                                    [f_tailList_4688
                                                                    [f_sndPair_4691
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4590]]]]]]]
                                                                    D_REDEEMER_4593]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4687
                                                                    v3_md_fields_4673]])
                                                                    [f_tailList_4688
                                                                    v3_md_fields_4673]])]))
                                                                    [f_sndPair_4691
                                                                    v3_md_pair_4670]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4660]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4687
                                                                    v3_shape_tail_35_4656]])
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_35_4656]])]))
                                                                    [f_headList_4687
                                                                    v3_si_fields_4654]])
                                                                    [f_tailList_4688
                                                                    v3_si_fields_4654]])]))
                                                                    [f_sndPair_4691
                                                                    v3_si_pair_4651]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4596]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_82_4637]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_80_4635]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_78_4633]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_76_4631]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_74_4629]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_72_4627]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_70_4625]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_68_4623]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_66_4621]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_64_4619]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_62_4617]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_60_4615]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_58_4613]])]))
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_56_4611]])]))
                                                                    [f_tailList_4688
                                                                    v3_txinfo_fields_4609]])]))
                                                                    [f_sndPair_4691
                                                                    v3_txinfo_pair_4606]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4590]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4687
                                                                    v3_shape_tail_133_4592]])
                                                                    [f_tailList_4688
                                                                    v3_shape_tail_133_4592]])]))
                                                             [f_headList_4687
                                                               v3_shape_tail_131_4589]])
                                                          [f_tailList_4688
                                                            v3_shape_tail_131_4589]])]))
                                                 [f_headList_4687
                                                   v3_ctx_fields_4587]])
                                              [f_tailList_4688
                                                v3_ctx_fields_4587]])]))
                                     [f_sndPair_4691 v3_ctx_pair_4584]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])