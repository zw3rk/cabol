(program 1.1.0
[(lam f_ifThenElse_4921
   [(lam f_headList_4922
      [(lam f_tailList_4923
         [(lam f_nullList_4924
            [(lam f_fstPair_4925
               [(lam f_sndPair_4926
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4921
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4813 (con integer 0))
                            (lam choose_data_case_4812 (con integer 1))
                            (lam choose_data_case_4811 (con integer 2))
                            (lam choose_data_case_4810 (con integer 3))
                            (lam choose_data_case_4809 (con integer 4))
                            (lam choose_data_case_4808 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4816
                             (force
                               [f_ifThenElse_4921
                                 [(builtin equalsInteger)
                                   [f_fstPair_4925 v3_ctx_pair_4816]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4819
                                      (force
                                        [f_ifThenElse_4921
                                          [f_nullList_4924 v3_ctx_fields_4819]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_140_4821
                                               [(lam D_TRANSACTION_4822
                                                  (force
                                                    [f_ifThenElse_4921
                                                      [f_nullList_4924
                                                        v3_shape_tail_140_4821]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_142_4824
                                                           [(lam D_REDEEMER_4825
                                                              (force
                                                                [f_ifThenElse_4921
                                                                  [f_nullList_4924
                                                                    v3_shape_tail_142_4824]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_144_4827
                                                                    [(lam SCRIPT_INFO_4828
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_144_4827]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4822
                                                                    (lam choose_data_case_4835
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4834
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4833
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4832
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4831
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4830
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4838
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4925
                                                                    v3_txinfo_pair_4838]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4841
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_txinfo_fields_4841]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_4843
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_65_4843]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_4845
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_67_4845]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4847
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_69_4847]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4849
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_71_4849]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4851
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_73_4851]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4853
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_75_4853]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4855
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_77_4855]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_4857
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_79_4857]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_4859
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_81_4859]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_4861
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_83_4861]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_4863
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_85_4863]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_4865
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_87_4865]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_4867
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_89_4867]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_4869
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_91_4869]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_4871
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_93_4871]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_93_4871]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4828
                                                                    (lam choose_data_case_4880
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4879
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4878
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4877
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4876
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4875
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4883
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4925
                                                                    v3_si_pair_4883]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4886
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_si_fields_4886]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_44_4888
                                                                    [(lam CURRENT_SPENDING_UTXO_4889
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_44_4888]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_46_4891
                                                                    [(lam v3_maybeDatum_4892
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_46_4891]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4892
                                                                    (lam choose_data_case_4899
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4898
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4897
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4896
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4895
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4894
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4902
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4925
                                                                    v3_md_pair_4902]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4905
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_md_fields_4905]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_28_4907
                                                                    [(lam D_DATUM_4908
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [f_nullList_4924
                                                                    v3_shape_tail_28_4907]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4921
                                                                    [(builtin equalsData)
                                                                    [f_headList_4922
                                                                    [f_tailList_4923
                                                                    [f_sndPair_4926
                                                                    [(builtin unConstrData)
                                                                    [f_headList_4922
                                                                    [(builtin unListData)
                                                                    [f_headList_4922
                                                                    [f_tailList_4923
                                                                    [f_tailList_4923
                                                                    v3_txinfo_fields_4841]]]]]]]]]
                                                                    D_REDEEMER_4825]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4922
                                                                    v3_md_fields_4905]])
                                                                    [f_tailList_4923
                                                                    v3_md_fields_4905]])]))
                                                                    [f_sndPair_4926
                                                                    v3_md_pair_4902]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4892]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4922
                                                                    v3_shape_tail_44_4888]])
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_44_4888]])]))
                                                                    [f_headList_4922
                                                                    v3_si_fields_4886]])
                                                                    [f_tailList_4923
                                                                    v3_si_fields_4886]])]))
                                                                    [f_sndPair_4926
                                                                    v3_si_pair_4883]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4828]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_91_4869]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_89_4867]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_87_4865]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_85_4863]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_83_4861]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_81_4859]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_79_4857]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_77_4855]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_75_4853]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_73_4851]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_71_4849]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_69_4847]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_67_4845]])]))
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_65_4843]])]))
                                                                    [f_tailList_4923
                                                                    v3_txinfo_fields_4841]])]))
                                                                    [f_sndPair_4926
                                                                    v3_txinfo_pair_4838]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4822]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4922
                                                                    v3_shape_tail_142_4824]])
                                                                    [f_tailList_4923
                                                                    v3_shape_tail_142_4824]])]))
                                                             [f_headList_4922
                                                               v3_shape_tail_140_4821]])
                                                          [f_tailList_4923
                                                            v3_shape_tail_140_4821]])]))
                                                 [f_headList_4922
                                                   v3_ctx_fields_4819]])
                                              [f_tailList_4923
                                                v3_ctx_fields_4819]])]))
                                     [f_sndPair_4926 v3_ctx_pair_4816]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])