(program 1.1.0
[(lam f_ifThenElse_6008
   [(lam f_headList_6009
      [(lam f_tailList_6010
         [(lam f_nullList_6011
            [(lam f_fstPair_6012
               [(lam f_sndPair_6013
                  (lam ctx_0
                    (force
                      [f_ifThenElse_6008
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5887 (con integer 0))
                            (lam choose_data_case_5886 (con integer 1))
                            (lam choose_data_case_5885 (con integer 2))
                            (lam choose_data_case_5884 (con integer 3))
                            (lam choose_data_case_5883 (con integer 4))
                            (lam choose_data_case_5882 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5890
                             (force
                               [f_ifThenElse_6008
                                 [(builtin equalsInteger)
                                   [f_fstPair_6012 v3_ctx_pair_5890]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5893
                                      (force
                                        [f_ifThenElse_6008
                                          [f_nullList_6011 v3_ctx_fields_5893]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_154_5895
                                               [(lam D_TRANSACTION_5896
                                                  (force
                                                    [f_ifThenElse_6008
                                                      [f_nullList_6011
                                                        v3_shape_tail_154_5895]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_156_5898
                                                           [(lam D_REDEEMER_5899
                                                              (force
                                                                [f_ifThenElse_6008
                                                                  [f_nullList_6011
                                                                    v3_shape_tail_156_5898]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_158_5901
                                                                    [(lam SCRIPT_INFO_5902
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_158_5901]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5896
                                                                    (lam choose_data_case_5909
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5908
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5907
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5906
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5905
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5904
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5912
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6012
                                                                    v3_txinfo_pair_5912]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5915
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_txinfo_fields_5915]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_5917
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_79_5917]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_5919
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_81_5919]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_5921
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_83_5921]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_5923
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_85_5923]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_5925
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_87_5925]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_5927
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_89_5927]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_5929
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_91_5929]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_5931
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_93_5931]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_95_5933
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_95_5933]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_97_5935
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_97_5935]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_99_5937
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_99_5937]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_101_5939
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_101_5939]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_103_5941
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_103_5941]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_105_5943
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_105_5943]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_107_5945
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_107_5945]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_107_5945]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5902
                                                                    (lam choose_data_case_5954
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5953
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5952
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5951
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5950
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5949
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5957
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6012
                                                                    v3_si_pair_5957]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5960
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_si_fields_5960]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_58_5962
                                                                    [(lam CURRENT_SPENDING_UTXO_5963
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_58_5962]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_60_5965
                                                                    [(lam v3_maybeDatum_5966
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_60_5965]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5966
                                                                    (lam choose_data_case_5973
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5972
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5971
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5970
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5969
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5968
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5976
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6012
                                                                    v3_md_pair_5976]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5979
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_md_fields_5979]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_42_5981
                                                                    [(lam D_DATUM_5982
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [f_nullList_6011
                                                                    v3_shape_tail_42_5981]
                                                                    (delay
                                                                    [(lam pat_len_6_5985
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsByteString)
                                                                    [(lam f_6000
                                                                    [(lam x_6003
                                                                    [f_6000
                                                                    (lam v_6004
                                                                    [x_6003
                                                                    x_6003
                                                                    v_6004])])
                                                                    (lam x_6001
                                                                    [f_6000
                                                                    (lam v_6002
                                                                    [x_6001
                                                                    x_6001
                                                                    v_6002])])])
                                                                    (lam self_1_5986
                                                                    (lam pos_3_5987
                                                                    (lam result_4_5988
                                                                    [(lam remaining_9_5989
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin lessThanInteger)
                                                                    remaining_9_5989
                                                                    pat_len_6_5985]
                                                                    (delay
                                                                    [(builtin appendByteString)
                                                                    result_4_5988
                                                                    [(builtin sliceByteString)
                                                                    pos_3_5987
                                                                    remaining_9_5989
                                                                    (con bytestring #41424341424341424341)]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6008
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sliceByteString)
                                                                    pos_3_5987
                                                                    pat_len_6_5985
                                                                    (con bytestring #41424341424341424341)]
                                                                    (con bytestring #41)]
                                                                    (delay
                                                                    [self_1_5986
                                                                    [(builtin addInteger)
                                                                    pos_3_5987
                                                                    pat_len_6_5985]
                                                                    [(builtin appendByteString)
                                                                    result_4_5988
                                                                    (con bytestring #58)]])
                                                                    (delay
                                                                    [self_1_5986
                                                                    [(builtin addInteger)
                                                                    pos_3_5987
                                                                    (con integer 1)]
                                                                    [(builtin appendByteString)
                                                                    result_4_5988
                                                                    [(builtin sliceByteString)
                                                                    pos_3_5987
                                                                    (con integer 1)
                                                                    (con bytestring #41424341424341424341)]]])]))]))
                                                                    [(builtin subtractInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41424341424341424341)]
                                                                    pos_3_5987]])))
                                                                    (con integer 0)
                                                                    (con bytestring #)]
                                                                    (con bytestring #58424358424358424358)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #41)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6009
                                                                    v3_md_fields_5979]])
                                                                    [f_tailList_6010
                                                                    v3_md_fields_5979]])]))
                                                                    [f_sndPair_6013
                                                                    v3_md_pair_5976]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5966]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6009
                                                                    v3_shape_tail_58_5962]])
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_58_5962]])]))
                                                                    [f_headList_6009
                                                                    v3_si_fields_5960]])
                                                                    [f_tailList_6010
                                                                    v3_si_fields_5960]])]))
                                                                    [f_sndPair_6013
                                                                    v3_si_pair_5957]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5902]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_105_5943]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_103_5941]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_101_5939]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_99_5937]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_97_5935]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_95_5933]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_93_5931]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_91_5929]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_89_5927]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_87_5925]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_85_5923]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_83_5921]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_81_5919]])]))
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_79_5917]])]))
                                                                    [f_tailList_6010
                                                                    v3_txinfo_fields_5915]])]))
                                                                    [f_sndPair_6013
                                                                    v3_txinfo_pair_5912]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5896]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6009
                                                                    v3_shape_tail_156_5898]])
                                                                    [f_tailList_6010
                                                                    v3_shape_tail_156_5898]])]))
                                                             [f_headList_6009
                                                               v3_shape_tail_154_5895]])
                                                          [f_tailList_6010
                                                            v3_shape_tail_154_5895]])]))
                                                 [f_headList_6009
                                                   v3_ctx_fields_5893]])
                                              [f_tailList_6010
                                                v3_ctx_fields_5893]])]))
                                     [f_sndPair_6013 v3_ctx_pair_5890]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])