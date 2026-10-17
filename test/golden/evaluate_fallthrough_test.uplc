(program 1.1.0
[(lam f_ifThenElse_4812
   [(lam f_headList_4813
      [(lam f_tailList_4814
         [(lam f_nullList_4815
            [(lam f_fstPair_4816
               [(lam f_sndPair_4817
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4812
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4705 (con integer 0))
                            (lam choose_data_case_4704 (con integer 1))
                            (lam choose_data_case_4703 (con integer 2))
                            (lam choose_data_case_4702 (con integer 3))
                            (lam choose_data_case_4701 (con integer 4))
                            (lam choose_data_case_4700 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4708
                             (force
                               [f_ifThenElse_4812
                                 [(builtin equalsInteger)
                                   [f_fstPair_4816 v3_ctx_pair_4708]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4711
                                      (force
                                        [f_ifThenElse_4812
                                          [f_nullList_4815 v3_ctx_fields_4711]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_136_4713
                                               [(lam v3txInfo_4714
                                                  (force
                                                    [f_ifThenElse_4812
                                                      [f_nullList_4815
                                                        v3_shape_tail_136_4713]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_138_4716
                                                           [(lam v3redeemer_4717
                                                              (force
                                                                [f_ifThenElse_4812
                                                                  [f_nullList_4815
                                                                    v3_shape_tail_138_4716]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_140_4719
                                                                    [(lam SCRIPT_INFO_4720
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_140_4719]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3txInfo_4714
                                                                    (lam choose_data_case_4727
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4726
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4725
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4724
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4723
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4722
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4730
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4816
                                                                    v3_txinfo_pair_4730]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4733
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_txinfo_fields_4733]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_4735
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_61_4735]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_4737
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_63_4737]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4739
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_65_4739]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4741
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_67_4741]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4743
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_69_4743]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4745
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_71_4745]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4747
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_73_4747]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4749
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_75_4749]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4751
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_77_4751]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_4753
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_79_4753]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_4755
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_81_4755]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_4757
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_83_4757]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_4759
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_85_4759]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_4761
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_87_4761]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_4763
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_89_4763]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_89_4763]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4720
                                                                    (lam choose_data_case_4772
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4771
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4770
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4769
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4768
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4767
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4775
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4816
                                                                    v3_si_pair_4775]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4778
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_si_fields_4778]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_40_4780
                                                                    [(lam CURRENT_SPENDING_UTXO_4781
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_40_4780]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_42_4783
                                                                    [(lam v3_maybeDatum_4784
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_42_4783]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4784
                                                                    (lam choose_data_case_4791
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4790
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4789
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4788
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4787
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4786
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4794
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4816
                                                                    v3_md_pair_4794]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4797
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_md_fields_4797]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_24_4799
                                                                    [(lam TEST_DATUM_4800
                                                                    (force
                                                                    [f_ifThenElse_4812
                                                                    [f_nullList_4815
                                                                    v3_shape_tail_24_4799]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4813
                                                                    v3_md_fields_4797]])
                                                                    [f_tailList_4814
                                                                    v3_md_fields_4797]])]))
                                                                    [f_sndPair_4817
                                                                    v3_md_pair_4794]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4784]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4813
                                                                    v3_shape_tail_40_4780]])
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_40_4780]])]))
                                                                    [f_headList_4813
                                                                    v3_si_fields_4778]])
                                                                    [f_tailList_4814
                                                                    v3_si_fields_4778]])]))
                                                                    [f_sndPair_4817
                                                                    v3_si_pair_4775]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4720]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_87_4761]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_85_4759]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_83_4757]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_81_4755]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_79_4753]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_77_4751]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_75_4749]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_73_4747]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_71_4745]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_69_4743]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_67_4741]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_65_4739]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_63_4737]])]))
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_61_4735]])]))
                                                                    [f_tailList_4814
                                                                    v3_txinfo_fields_4733]])]))
                                                                    [f_sndPair_4817
                                                                    v3_txinfo_pair_4730]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3txInfo_4714]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4813
                                                                    v3_shape_tail_138_4716]])
                                                                    [f_tailList_4814
                                                                    v3_shape_tail_138_4716]])]))
                                                             [f_headList_4813
                                                               v3_shape_tail_136_4713]])
                                                          [f_tailList_4814
                                                            v3_shape_tail_136_4713]])]))
                                                 [f_headList_4813
                                                   v3_ctx_fields_4711]])
                                              [f_tailList_4814
                                                v3_ctx_fields_4711]])]))
                                     [f_sndPair_4817 v3_ctx_pair_4708]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])