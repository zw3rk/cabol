(program 1.1.0
[(lam f_ifThenElse_5984
   [(lam f_headList_5985
      [(lam f_tailList_5986
         [(lam f_nullList_5987
            [(lam f_fstPair_5988
               [(lam f_sndPair_5989
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5984
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5864 (con integer 0))
                            (lam choose_data_case_5863 (con integer 1))
                            (lam choose_data_case_5862 (con integer 2))
                            (lam choose_data_case_5861 (con integer 3))
                            (lam choose_data_case_5860 (con integer 4))
                            (lam choose_data_case_5859 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5867
                             (force
                               [f_ifThenElse_5984
                                 [(builtin equalsInteger)
                                   [f_fstPair_5988 v3_ctx_pair_5867]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5870
                                      (force
                                        [f_ifThenElse_5984
                                          [f_nullList_5987 v3_ctx_fields_5870]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_145_5872
                                               [(lam SCRIPT_TRANSACTION_5873
                                                  (force
                                                    [f_ifThenElse_5984
                                                      [f_nullList_5987
                                                        v3_shape_tail_145_5872]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_147_5875
                                                           [(lam HELLO_REDEEMER_5876
                                                              (force
                                                                [f_ifThenElse_5984
                                                                  [f_nullList_5987
                                                                    v3_shape_tail_147_5875]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_149_5878
                                                                    [(lam SCRIPT_INFO_5879
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_149_5878]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_TRANSACTION_5873
                                                                    (lam choose_data_case_5886
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5885
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5884
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5883
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5882
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5881
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5889
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5988
                                                                    v3_txinfo_pair_5889]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5892
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_txinfo_fields_5892]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_5894
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_70_5894]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_5896
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_72_5896]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_5898
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_74_5898]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_5900
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_76_5900]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_5902
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_78_5902]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5904
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_80_5904]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5906
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_82_5906]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5908
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_84_5908]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5910
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_86_5910]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5912
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_88_5912]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5914
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_90_5914]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5916
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_92_5916]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5918
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_94_5918]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5920
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_96_5920]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5922
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_98_5922]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_98_5922]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5879
                                                                    (lam choose_data_case_5931
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5930
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5929
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5928
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5927
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5926
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5934
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5988
                                                                    v3_si_pair_5934]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5937
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_si_fields_5937]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_49_5939
                                                                    [(lam CURRENT_SPENDING_UTXO_5940
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_49_5939]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_5942
                                                                    [(lam v3_maybeDatum_5943
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_51_5942]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5943
                                                                    (lam choose_data_case_5950
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5949
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5948
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5947
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5946
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5945
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5953
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5988
                                                                    v3_md_pair_5953]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5956
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_md_fields_5956]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_33_5958
                                                                    [(lam HELLO_DATUM_5959
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    v3_shape_tail_33_5958]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_5985
                                                                    [f_sndPair_5989
                                                                    [(builtin unConstrData)
                                                                    HELLO_REDEEMER_5876]]]]
                                                                    (con bytestring #48656c6c6f2c20576f726c6421)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(lam f_5975
                                                                    [(lam x_5978
                                                                    [f_5975
                                                                    (lam v_5979
                                                                    [x_5978
                                                                    x_5978
                                                                    v_5979])])
                                                                    (lam x_5976
                                                                    [f_5975
                                                                    (lam v_5977
                                                                    [x_5976
                                                                    x_5976
                                                                    v_5977])])])
                                                                    (lam contains_rec_5972
                                                                    (lam elem_5973
                                                                    (lam lst_5974
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [f_nullList_5987
                                                                    lst_5974]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5984
                                                                    [(builtin equalsData)
                                                                    elem_5973
                                                                    [f_headList_5985
                                                                    lst_5974]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_5972
                                                                    elem_5973
                                                                    [f_tailList_5986
                                                                    lst_5974]])]))]))))
                                                                    [f_headList_5985
                                                                    [f_sndPair_5989
                                                                    [(builtin unConstrData)
                                                                    HELLO_DATUM_5959]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_5985
                                                                    [f_tailList_5986
                                                                    [f_tailList_5986
                                                                    [f_tailList_5986
                                                                    [f_tailList_5986
                                                                    [f_tailList_5986
                                                                    [f_tailList_5986
                                                                    [f_tailList_5986
                                                                    [f_tailList_5986
                                                                    v3_txinfo_fields_5892]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5985
                                                                    v3_md_fields_5956]])
                                                                    [f_tailList_5986
                                                                    v3_md_fields_5956]])]))
                                                                    [f_sndPair_5989
                                                                    v3_md_pair_5953]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5943]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5985
                                                                    v3_shape_tail_49_5939]])
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_49_5939]])]))
                                                                    [f_headList_5985
                                                                    v3_si_fields_5937]])
                                                                    [f_tailList_5986
                                                                    v3_si_fields_5937]])]))
                                                                    [f_sndPair_5989
                                                                    v3_si_pair_5934]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5879]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_96_5920]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_94_5918]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_92_5916]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_90_5914]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_88_5912]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_86_5910]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_84_5908]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_82_5906]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_80_5904]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_78_5902]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_76_5900]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_74_5898]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_72_5896]])]))
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_70_5894]])]))
                                                                    [f_tailList_5986
                                                                    v3_txinfo_fields_5892]])]))
                                                                    [f_sndPair_5989
                                                                    v3_txinfo_pair_5889]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_5873]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5985
                                                                    v3_shape_tail_147_5875]])
                                                                    [f_tailList_5986
                                                                    v3_shape_tail_147_5875]])]))
                                                             [f_headList_5985
                                                               v3_shape_tail_145_5872]])
                                                          [f_tailList_5986
                                                            v3_shape_tail_145_5872]])]))
                                                 [f_headList_5985
                                                   v3_ctx_fields_5870]])
                                              [f_tailList_5986
                                                v3_ctx_fields_5870]])]))
                                     [f_sndPair_5989 v3_ctx_pair_5867]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])