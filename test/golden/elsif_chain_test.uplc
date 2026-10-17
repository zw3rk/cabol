(program 1.1.0
[(lam f_ifThenElse_4738
   [(lam f_headList_4739
      [(lam f_tailList_4740
         [(lam f_nullList_4741
            [(lam f_fstPair_4742
               [(lam f_sndPair_4743
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4738
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4632 (con integer 0))
                            (lam choose_data_case_4631 (con integer 1))
                            (lam choose_data_case_4630 (con integer 2))
                            (lam choose_data_case_4629 (con integer 3))
                            (lam choose_data_case_4628 (con integer 4))
                            (lam choose_data_case_4627 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4635
                             (force
                               [f_ifThenElse_4738
                                 [(builtin equalsInteger)
                                   [f_fstPair_4742 v3_ctx_pair_4635]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4638
                                      (force
                                        [f_ifThenElse_4738
                                          [f_nullList_4741 v3_ctx_fields_4638]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_132_4640
                                               [(lam D_TRANSACTION_4641
                                                  (force
                                                    [f_ifThenElse_4738
                                                      [f_nullList_4741
                                                        v3_shape_tail_132_4640]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_134_4643
                                                           [(lam D_REDEEMER_4644
                                                              (force
                                                                [f_ifThenElse_4738
                                                                  [f_nullList_4741
                                                                    v3_shape_tail_134_4643]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_136_4646
                                                                    [(lam SCRIPT_INFO_4647
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_136_4646]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4641
                                                                    (lam choose_data_case_4654
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4653
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4652
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4651
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4650
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4649
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4657
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4742
                                                                    v3_txinfo_pair_4657]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4660
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_txinfo_fields_4660]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_4662
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_57_4662]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_4664
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_59_4664]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4666
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_61_4666]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4668
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_63_4668]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4670
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_65_4670]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4672
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_67_4672]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4674
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_69_4674]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4676
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_71_4676]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4678
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_73_4678]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4680
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_75_4680]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4682
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_77_4682]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_4684
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_79_4684]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_4686
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_81_4686]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_4688
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_83_4688]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_4690
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_85_4690]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_85_4690]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4647
                                                                    (lam choose_data_case_4699
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4698
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4697
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4696
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4695
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4694
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4702
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4742
                                                                    v3_si_pair_4702]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4705
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_si_fields_4705]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_36_4707
                                                                    [(lam CURRENT_SPENDING_UTXO_4708
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_36_4707]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_38_4710
                                                                    [(lam v3_maybeDatum_4711
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_38_4710]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4711
                                                                    (lam choose_data_case_4718
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4717
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4716
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4715
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4714
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4713
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4721
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4742
                                                                    v3_md_pair_4721]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4724
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_md_fields_4724]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_20_4726
                                                                    [(lam D_DATUM_4727
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [f_nullList_4741
                                                                    v3_shape_tail_20_4726]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_4739
                                                                    [f_sndPair_4743
                                                                    [(builtin unConstrData)
                                                                    D_DATUM_4727]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_4739
                                                                    [f_sndPair_4743
                                                                    [(builtin unConstrData)
                                                                    D_DATUM_4727]]]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4738
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_4739
                                                                    [f_sndPair_4743
                                                                    [(builtin unConstrData)
                                                                    D_DATUM_4727]]]]
                                                                    (con integer 3)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4739
                                                                    v3_md_fields_4724]])
                                                                    [f_tailList_4740
                                                                    v3_md_fields_4724]])]))
                                                                    [f_sndPair_4743
                                                                    v3_md_pair_4721]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4711]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4739
                                                                    v3_shape_tail_36_4707]])
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_36_4707]])]))
                                                                    [f_headList_4739
                                                                    v3_si_fields_4705]])
                                                                    [f_tailList_4740
                                                                    v3_si_fields_4705]])]))
                                                                    [f_sndPair_4743
                                                                    v3_si_pair_4702]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4647]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_83_4688]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_81_4686]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_79_4684]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_77_4682]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_75_4680]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_73_4678]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_71_4676]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_69_4674]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_67_4672]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_65_4670]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_63_4668]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_61_4666]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_59_4664]])]))
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_57_4662]])]))
                                                                    [f_tailList_4740
                                                                    v3_txinfo_fields_4660]])]))
                                                                    [f_sndPair_4743
                                                                    v3_txinfo_pair_4657]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4641]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4739
                                                                    v3_shape_tail_134_4643]])
                                                                    [f_tailList_4740
                                                                    v3_shape_tail_134_4643]])]))
                                                             [f_headList_4739
                                                               v3_shape_tail_132_4640]])
                                                          [f_tailList_4740
                                                            v3_shape_tail_132_4640]])]))
                                                 [f_headList_4739
                                                   v3_ctx_fields_4638]])
                                              [f_tailList_4740
                                                v3_ctx_fields_4638]])]))
                                     [f_sndPair_4743 v3_ctx_pair_4635]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])