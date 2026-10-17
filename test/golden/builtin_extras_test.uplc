(program 1.1.0
[(lam f_ifThenElse_4677
   [(lam f_headList_4678
      [(lam f_tailList_4679
         [(lam f_nullList_4680
            [(lam f_fstPair_4681
               [(lam f_sndPair_4682
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4677
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4572 (con integer 0))
                            (lam choose_data_case_4571 (con integer 1))
                            (lam choose_data_case_4570 (con integer 2))
                            (lam choose_data_case_4569 (con integer 3))
                            (lam choose_data_case_4568 (con integer 4))
                            (lam choose_data_case_4567 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4575
                             (force
                               [f_ifThenElse_4677
                                 [(builtin equalsInteger)
                                   [f_fstPair_4681 v3_ctx_pair_4575]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4578
                                      (force
                                        [f_ifThenElse_4677
                                          [f_nullList_4680 v3_ctx_fields_4578]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_141_4580
                                               [(lam D_TRANSACTION_4581
                                                  (force
                                                    [f_ifThenElse_4677
                                                      [f_nullList_4680
                                                        v3_shape_tail_141_4580]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_143_4583
                                                           [(lam D_REDEEMER_4584
                                                              (force
                                                                [f_ifThenElse_4677
                                                                  [f_nullList_4680
                                                                    v3_shape_tail_143_4583]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_145_4586
                                                                    [(lam SCRIPT_INFO_4587
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_145_4586]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4581
                                                                    (lam choose_data_case_4594
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4593
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4592
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4591
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4590
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4589
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4597
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4681
                                                                    v3_txinfo_pair_4597]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4600
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_txinfo_fields_4600]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_66_4602
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_66_4602]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_68_4604
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_68_4604]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_4606
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_70_4606]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_4608
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_72_4608]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_4610
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_74_4610]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_4612
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_76_4612]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_4614
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_78_4614]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_4616
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_80_4616]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_4618
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_82_4618]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_4620
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_84_4620]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_4622
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_86_4622]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_4624
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_88_4624]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_4626
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_90_4626]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_4628
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_92_4628]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_4630
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_94_4630]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_94_4630]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4587
                                                                    (lam choose_data_case_4639
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4638
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4637
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4636
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4635
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4634
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4642
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4681
                                                                    v3_si_pair_4642]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4645
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_si_fields_4645]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_45_4647
                                                                    [(lam CURRENT_SPENDING_UTXO_4648
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_45_4647]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_47_4650
                                                                    [(lam v3_maybeDatum_4651
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_47_4650]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4651
                                                                    (lam choose_data_case_4658
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4657
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4656
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4655
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4654
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4653
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4661
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4681
                                                                    v3_md_pair_4661]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4664
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_md_fields_4664]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_29_4666
                                                                    [(lam D_DATUM_4667
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [f_nullList_4680
                                                                    v3_shape_tail_29_4666]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsByteString)
                                                                    [(builtin consByteString)
                                                                    (con integer 65)
                                                                    (con bytestring #424344)]
                                                                    (con bytestring #41424344)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsByteString)
                                                                    [(builtin xorByteString)
                                                                    (con bool False)
                                                                    [(builtin xorByteString)
                                                                    (con bool False)
                                                                    (con bytestring #4142)
                                                                    (con bytestring #4344)]
                                                                    (con bytestring #4344)]
                                                                    (con bytestring #4142)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4677
                                                                    [(builtin equalsInteger)
                                                                    [(builtin byteStringToInteger)
                                                                    (con bool True)
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 4)
                                                                    (con integer 12345)]]
                                                                    (con integer 12345)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4678
                                                                    v3_md_fields_4664]])
                                                                    [f_tailList_4679
                                                                    v3_md_fields_4664]])]))
                                                                    [f_sndPair_4682
                                                                    v3_md_pair_4661]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4651]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4678
                                                                    v3_shape_tail_45_4647]])
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_45_4647]])]))
                                                                    [f_headList_4678
                                                                    v3_si_fields_4645]])
                                                                    [f_tailList_4679
                                                                    v3_si_fields_4645]])]))
                                                                    [f_sndPair_4682
                                                                    v3_si_pair_4642]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4587]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_92_4628]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_90_4626]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_88_4624]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_86_4622]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_84_4620]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_82_4618]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_80_4616]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_78_4614]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_76_4612]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_74_4610]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_72_4608]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_70_4606]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_68_4604]])]))
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_66_4602]])]))
                                                                    [f_tailList_4679
                                                                    v3_txinfo_fields_4600]])]))
                                                                    [f_sndPair_4682
                                                                    v3_txinfo_pair_4597]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4581]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4678
                                                                    v3_shape_tail_143_4583]])
                                                                    [f_tailList_4679
                                                                    v3_shape_tail_143_4583]])]))
                                                             [f_headList_4678
                                                               v3_shape_tail_141_4580]])
                                                          [f_tailList_4679
                                                            v3_shape_tail_141_4580]])]))
                                                 [f_headList_4678
                                                   v3_ctx_fields_4578]])
                                              [f_tailList_4679
                                                v3_ctx_fields_4578]])]))
                                     [f_sndPair_4682 v3_ctx_pair_4575]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])