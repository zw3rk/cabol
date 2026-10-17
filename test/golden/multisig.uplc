(program 1.1.0
[(lam f_ifThenElse_8978
   [(lam f_headList_8979
      [(lam f_tailList_8980
         [(lam f_nullList_8981
            [(lam f_fstPair_8982
               [(lam f_sndPair_8983
                  [(lam Z_8972
                     (lam ctx_0
                       (force
                         [f_ifThenElse_8978
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_8818 (con integer 0))
                               (lam choose_data_case_8817 (con integer 1))
                               (lam choose_data_case_8816 (con integer 2))
                               (lam choose_data_case_8815 (con integer 3))
                               (lam choose_data_case_8814 (con integer 4))
                               (lam choose_data_case_8813 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_8821
                                (force
                                  [f_ifThenElse_8978
                                    [(builtin equalsInteger)
                                      [f_fstPair_8982 v3_ctx_pair_8821]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_8824
                                         (force
                                           [f_ifThenElse_8978
                                             [f_nullList_8981
                                               v3_ctx_fields_8824]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_184_8826
                                                  [(lam MULTISIG_TRANSACTION_8827
                                                     (force
                                                       [f_ifThenElse_8978
                                                         [f_nullList_8981
                                                           v3_shape_tail_184_8826]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_186_8829
                                                              [(lam MULTISIG_REDEEMER_8830
                                                                 (force
                                                                   [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_186_8829]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_188_8832
                                                                    [(lam SCRIPT_INFO_8833
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_188_8832]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    MULTISIG_TRANSACTION_8827
                                                                    (lam choose_data_case_8840
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8839
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8838
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8837
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8836
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8835
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_8843
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8982
                                                                    v3_txinfo_pair_8843]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_8846
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_txinfo_fields_8846]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_109_8848
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_109_8848]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_111_8850
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_111_8850]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_113_8852
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_113_8852]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_115_8854
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_115_8854]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_117_8856
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_117_8856]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_119_8858
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_119_8858]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_121_8860
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_121_8860]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_123_8862
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_123_8862]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_125_8864
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_125_8864]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_127_8866
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_127_8866]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_129_8868
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_129_8868]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_131_8870
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_131_8870]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_133_8872
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_133_8872]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_135_8874
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_135_8874]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_137_8876
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_137_8876]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_137_8876]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_8833
                                                                    (lam choose_data_case_8885
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8884
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8883
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8882
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8881
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8880
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_8888
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8982
                                                                    v3_si_pair_8888]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_8891
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_si_fields_8891]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_8893
                                                                    [(lam CURRENT_SPENDING_UTXO_8894
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_88_8893]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_8896
                                                                    [(lam v3_maybeDatum_8897
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_90_8896]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_8897
                                                                    (lam choose_data_case_8904
                                                                    (con integer 0))
                                                                    (lam choose_data_case_8903
                                                                    (con integer 1))
                                                                    (lam choose_data_case_8902
                                                                    (con integer 2))
                                                                    (lam choose_data_case_8901
                                                                    (con integer 3))
                                                                    (lam choose_data_case_8900
                                                                    (con integer 4))
                                                                    (lam choose_data_case_8899
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_8907
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_8982
                                                                    v3_md_pair_8907]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_8910
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_md_fields_8910]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_8912
                                                                    [(lam MULTISIG_DATUM_8913
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    v3_shape_tail_72_8912]
                                                                    (delay
                                                                    [Z_8972
                                                                    (lam self_6_8915
                                                                    (lam WS_SIGNER_INDEX_8916
                                                                    (lam WS_SIGNATURE_COUNT_8917
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    WS_SIGNER_INDEX_8916]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin lessThanInteger)
                                                                    WS_SIGNATURE_COUNT_8917
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [Z_8972
                                                                    (lam self_30_8935
                                                                    (lam lst_32_8936
                                                                    (lam item_33_8937
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [f_nullList_8981
                                                                    lst_32_8936]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsData)
                                                                    [f_headList_8979
                                                                    lst_32_8936]
                                                                    item_33_8937]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [self_30_8935
                                                                    [f_tailList_8980
                                                                    lst_32_8936]
                                                                    item_33_8937])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_8979
                                                                    [f_tailList_8980
                                                                    [f_tailList_8980
                                                                    [f_tailList_8980
                                                                    [f_tailList_8980
                                                                    [f_tailList_8980
                                                                    [f_tailList_8980
                                                                    [f_tailList_8980
                                                                    [f_tailList_8980
                                                                    [f_sndPair_8983
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_TRANSACTION_8827]]]]]]]]]]]]
                                                                    [Z_8972
                                                                    (lam self_14_8949
                                                                    (lam fnd_lst_15_8950
                                                                    (lam fnd_idx_16_8951
                                                                    (force
                                                                    [f_ifThenElse_8978
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_16_8951
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [f_headList_8979
                                                                    fnd_lst_15_8950])
                                                                    (delay
                                                                    [self_14_8949
                                                                    [f_tailList_8980
                                                                    fnd_lst_15_8950]
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_16_8951
                                                                    (con integer 1)]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_8979
                                                                    [f_sndPair_8983
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM_8913]]]]
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_INDEX_8916
                                                                    (con integer 1)]]]
                                                                    (delay
                                                                    [self_6_8915
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_8916
                                                                    (con integer 1)]
                                                                    [(builtin addInteger)
                                                                    WS_SIGNATURE_COUNT_8917
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_6_8915
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_8916
                                                                    (con integer 1)]
                                                                    WS_SIGNATURE_COUNT_8917])]))]))))
                                                                    (con integer 1)
                                                                    (con integer 0)])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8979
                                                                    v3_md_fields_8910]])
                                                                    [f_tailList_8980
                                                                    v3_md_fields_8910]])]))
                                                                    [f_sndPair_8983
                                                                    v3_md_pair_8907]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_8897]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8979
                                                                    v3_shape_tail_88_8893]])
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_88_8893]])]))
                                                                    [f_headList_8979
                                                                    v3_si_fields_8891]])
                                                                    [f_tailList_8980
                                                                    v3_si_fields_8891]])]))
                                                                    [f_sndPair_8983
                                                                    v3_si_pair_8888]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_8833]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_135_8874]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_133_8872]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_131_8870]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_129_8868]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_127_8866]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_125_8864]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_123_8862]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_121_8860]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_119_8858]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_117_8856]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_115_8854]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_113_8852]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_111_8850]])]))
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_109_8848]])]))
                                                                    [f_tailList_8980
                                                                    v3_txinfo_fields_8846]])]))
                                                                    [f_sndPair_8983
                                                                    v3_txinfo_pair_8843]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_TRANSACTION_8827]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_8979
                                                                    v3_shape_tail_186_8829]])
                                                                    [f_tailList_8980
                                                                    v3_shape_tail_186_8829]])]))
                                                                [f_headList_8979
                                                                  v3_shape_tail_184_8826]])
                                                             [f_tailList_8980
                                                               v3_shape_tail_184_8826]])]))
                                                    [f_headList_8979
                                                      v3_ctx_fields_8824]])
                                                 [f_tailList_8980
                                                   v3_ctx_fields_8824]])]))
                                        [f_sndPair_8983 v3_ctx_pair_8821]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_8973
                      [(lam x_8974
                         [f_8973 (lam v_8975 [x_8974 x_8974 v_8975])])
                        (lam x_8976
                          [f_8973 (lam v_8977 [x_8976 x_8976 v_8977])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])