(program 1.1.0
[(lam f_ifThenElse_6047
   [(lam f_headList_6048
      [(lam f_tailList_6049
         [(lam f_nullList_6050
            [(lam f_fstPair_6051
               [(lam f_sndPair_6052
                  (lam ctx_0
                    (force
                      [f_ifThenElse_6047
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5927 (con integer 0))
                            (lam choose_data_case_5926 (con integer 1))
                            (lam choose_data_case_5925 (con integer 2))
                            (lam choose_data_case_5924 (con integer 3))
                            (lam choose_data_case_5923 (con integer 4))
                            (lam choose_data_case_5922 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5930
                             (force
                               [f_ifThenElse_6047
                                 [(builtin equalsInteger)
                                   [f_fstPair_6051 v3_ctx_pair_5930]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5933
                                      (force
                                        [f_ifThenElse_6047
                                          [f_nullList_6050 v3_ctx_fields_5933]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_165_5935
                                               [(lam D_TRANSACTION_5936
                                                  (force
                                                    [f_ifThenElse_6047
                                                      [f_nullList_6050
                                                        v3_shape_tail_165_5935]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_167_5938
                                                           [(lam D_REDEEMER_5939
                                                              (force
                                                                [f_ifThenElse_6047
                                                                  [f_nullList_6050
                                                                    v3_shape_tail_167_5938]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_169_5941
                                                                    [(lam SCRIPT_INFO_5942
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_169_5941]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5936
                                                                    (lam choose_data_case_5949
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5948
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5947
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5946
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5945
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5944
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5952
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6051
                                                                    v3_txinfo_pair_5952]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5955
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_txinfo_fields_5955]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5957
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_90_5957]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5959
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_92_5959]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5961
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_94_5961]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5963
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_96_5963]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5965
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_98_5965]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_5967
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_100_5967]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_5969
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_102_5969]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_104_5971
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_104_5971]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_106_5973
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_106_5973]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_108_5975
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_108_5975]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_110_5977
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_110_5977]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_112_5979
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_112_5979]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_114_5981
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_114_5981]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_116_5983
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_116_5983]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_118_5985
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_118_5985]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_118_5985]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5942
                                                                    (lam choose_data_case_5994
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5993
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5992
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5991
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5990
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5989
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5997
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6051
                                                                    v3_si_pair_5997]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_6000
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_si_fields_6000]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_6002
                                                                    [(lam CURRENT_SPENDING_UTXO_6003
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_69_6002]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_6005
                                                                    [(lam v3_maybeDatum_6006
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_71_6005]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_6006
                                                                    (lam choose_data_case_6013
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6012
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6011
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6010
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6009
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6008
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_6016
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6051
                                                                    v3_md_pair_6016]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_6019
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_md_fields_6019]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_6021
                                                                    [(lam D_DATUM_6022
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [f_nullList_6050
                                                                    v3_shape_tail_53_6021]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6047
                                                                    [(builtin equalsData)
                                                                    [f_headList_6048
                                                                    [f_sndPair_6052
                                                                    [(builtin unConstrData)
                                                                    [f_headList_6048
                                                                    [f_tailList_6049
                                                                    [f_tailList_6049
                                                                    [f_sndPair_6052
                                                                    [(builtin unConstrData)
                                                                    [f_headList_6048
                                                                    [(builtin unListData)
                                                                    [f_headList_6048
                                                                    [f_tailList_6049
                                                                    [f_tailList_6049
                                                                    v3_txinfo_fields_5955]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin bData)
                                                                    (con bytestring #61626364616263646162636461626364616263646162636461626364)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 1000000)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 9999999)]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6048
                                                                    v3_md_fields_6019]])
                                                                    [f_tailList_6049
                                                                    v3_md_fields_6019]])]))
                                                                    [f_sndPair_6052
                                                                    v3_md_pair_6016]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_6006]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6048
                                                                    v3_shape_tail_69_6002]])
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_69_6002]])]))
                                                                    [f_headList_6048
                                                                    v3_si_fields_6000]])
                                                                    [f_tailList_6049
                                                                    v3_si_fields_6000]])]))
                                                                    [f_sndPair_6052
                                                                    v3_si_pair_5997]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5942]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_116_5983]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_114_5981]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_112_5979]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_110_5977]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_108_5975]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_106_5973]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_104_5971]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_102_5969]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_100_5967]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_98_5965]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_96_5963]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_94_5961]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_92_5959]])]))
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_90_5957]])]))
                                                                    [f_tailList_6049
                                                                    v3_txinfo_fields_5955]])]))
                                                                    [f_sndPair_6052
                                                                    v3_txinfo_pair_5952]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5936]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6048
                                                                    v3_shape_tail_167_5938]])
                                                                    [f_tailList_6049
                                                                    v3_shape_tail_167_5938]])]))
                                                             [f_headList_6048
                                                               v3_shape_tail_165_5935]])
                                                          [f_tailList_6049
                                                            v3_shape_tail_165_5935]])]))
                                                 [f_headList_6048
                                                   v3_ctx_fields_5933]])
                                              [f_tailList_6049
                                                v3_ctx_fields_5933]])]))
                                     [f_sndPair_6052 v3_ctx_pair_5930]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])