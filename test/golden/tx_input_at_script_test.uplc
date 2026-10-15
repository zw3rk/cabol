(program 1.1.0
[(lam f_ifThenElse_7090
   [(lam f_headList_7091
      [(lam f_tailList_7092
         [(lam f_nullList_7093
            [(lam f_fstPair_7094
               [(lam f_sndPair_7095
                  (lam ctx_0
                    (force
                      [f_ifThenElse_7090
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_6960 (con integer 0))
                            (lam choose_data_case_6959 (con integer 1))
                            (lam choose_data_case_6958 (con integer 2))
                            (lam choose_data_case_6957 (con integer 3))
                            (lam choose_data_case_6956 (con integer 4))
                            (lam choose_data_case_6955 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_6963
                             (force
                               [f_ifThenElse_7090
                                 [(builtin equalsInteger)
                                   [f_fstPair_7094 v3_ctx_pair_6963]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_6966
                                      (force
                                        [f_ifThenElse_7090
                                          [f_nullList_7093 v3_ctx_fields_6966]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_166_6968
                                               [(lam D_TRANSACTION_6969
                                                  (force
                                                    [f_ifThenElse_7090
                                                      [f_nullList_7093
                                                        v3_shape_tail_166_6968]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_168_6971
                                                           [(lam D_REDEEMER_6972
                                                              (force
                                                                [f_ifThenElse_7090
                                                                  [f_nullList_7093
                                                                    v3_shape_tail_168_6971]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_170_6974
                                                                    [(lam SCRIPT_INFO_6975
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_170_6974]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_6969
                                                                    (lam choose_data_case_6982
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6981
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6980
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6979
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6978
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6977
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_6985
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_7094
                                                                    v3_txinfo_pair_6985]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_6988
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_txinfo_fields_6988]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_6990
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_91_6990]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_6992
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_93_6992]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_95_6994
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_95_6994]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_97_6996
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_97_6996]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_99_6998
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_99_6998]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_101_7000
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_101_7000]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_103_7002
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_103_7002]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_105_7004
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_105_7004]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_107_7006
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_107_7006]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_109_7008
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_109_7008]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_111_7010
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_111_7010]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_113_7012
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_113_7012]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_115_7014
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_115_7014]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_117_7016
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_117_7016]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_119_7018
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_119_7018]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_119_7018]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_6975
                                                                    (lam choose_data_case_7027
                                                                    (con integer 0))
                                                                    (lam choose_data_case_7026
                                                                    (con integer 1))
                                                                    (lam choose_data_case_7025
                                                                    (con integer 2))
                                                                    (lam choose_data_case_7024
                                                                    (con integer 3))
                                                                    (lam choose_data_case_7023
                                                                    (con integer 4))
                                                                    (lam choose_data_case_7022
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_7030
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_7094
                                                                    v3_si_pair_7030]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_7033
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_si_fields_7033]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_7035
                                                                    [(lam CURRENT_SPENDING_UTXO_7036
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_70_7035]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_7038
                                                                    [(lam v3_maybeDatum_7039
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_72_7038]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_7039
                                                                    (lam choose_data_case_7046
                                                                    (con integer 0))
                                                                    (lam choose_data_case_7045
                                                                    (con integer 1))
                                                                    (lam choose_data_case_7044
                                                                    (con integer 2))
                                                                    (lam choose_data_case_7043
                                                                    (con integer 3))
                                                                    (lam choose_data_case_7042
                                                                    (con integer 4))
                                                                    (lam choose_data_case_7041
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_7049
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_7094
                                                                    v3_md_pair_7049]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_7052
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_md_fields_7052]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_54_7054
                                                                    [(lam D_DATUM_7055
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    v3_shape_tail_54_7054]
                                                                    (delay
                                                                    [(lam ignore_52_7089
                                                                    (con unit ()))
                                                                    [(lam f_7083
                                                                    [(lam x_7086
                                                                    [f_7083
                                                                    (lam v_7087
                                                                    [x_7086
                                                                    x_7086
                                                                    v_7087])])
                                                                    (lam x_7084
                                                                    [f_7083
                                                                    (lam v_7085
                                                                    [x_7084
                                                                    x_7084
                                                                    v_7085])])])
                                                                    (lam atin_self_5_7061
                                                                    (lam atin_lst_6_7062
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [f_nullList_7093
                                                                    atin_lst_6_7062]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam atin_cred_pair_14_7075
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_7094
                                                                    atin_cred_pair_14_7075]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7090
                                                                    [(builtin equalsData)
                                                                    [f_headList_7091
                                                                    [f_sndPair_7095
                                                                    atin_cred_pair_14_7075]]
                                                                    [(builtin bData)
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [atin_self_5_7061
                                                                    [f_tailList_7092
                                                                    atin_lst_6_7062]])]))
                                                                    (delay
                                                                    [atin_self_5_7061
                                                                    [f_tailList_7092
                                                                    atin_lst_6_7062]])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_7091
                                                                    [f_sndPair_7095
                                                                    [(builtin unConstrData)
                                                                    [f_headList_7091
                                                                    [f_sndPair_7095
                                                                    [(builtin unConstrData)
                                                                    [f_headList_7091
                                                                    [f_tailList_7092
                                                                    [f_sndPair_7095
                                                                    [(builtin unConstrData)
                                                                    [f_headList_7091
                                                                    atin_lst_6_7062]]]]]]]]]]]]])])))
                                                                    [(builtin unListData)
                                                                    [f_headList_7091
                                                                    [f_sndPair_7095
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_6969]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_7091
                                                                    v3_md_fields_7052]])
                                                                    [f_tailList_7092
                                                                    v3_md_fields_7052]])]))
                                                                    [f_sndPair_7095
                                                                    v3_md_pair_7049]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_7039]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_7091
                                                                    v3_shape_tail_70_7035]])
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_70_7035]])]))
                                                                    [f_headList_7091
                                                                    v3_si_fields_7033]])
                                                                    [f_tailList_7092
                                                                    v3_si_fields_7033]])]))
                                                                    [f_sndPair_7095
                                                                    v3_si_pair_7030]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_6975]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_117_7016]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_115_7014]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_113_7012]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_111_7010]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_109_7008]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_107_7006]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_105_7004]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_103_7002]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_101_7000]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_99_6998]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_97_6996]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_95_6994]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_93_6992]])]))
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_91_6990]])]))
                                                                    [f_tailList_7092
                                                                    v3_txinfo_fields_6988]])]))
                                                                    [f_sndPair_7095
                                                                    v3_txinfo_pair_6985]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_6969]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_7091
                                                                    v3_shape_tail_168_6971]])
                                                                    [f_tailList_7092
                                                                    v3_shape_tail_168_6971]])]))
                                                             [f_headList_7091
                                                               v3_shape_tail_166_6968]])
                                                          [f_tailList_7092
                                                            v3_shape_tail_166_6968]])]))
                                                 [f_headList_7091
                                                   v3_ctx_fields_6966]])
                                              [f_tailList_7092
                                                v3_ctx_fields_6966]])]))
                                     [f_sndPair_7095 v3_ctx_pair_6963]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])