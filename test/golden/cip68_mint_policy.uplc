(program 1.1.0
[(lam f_ifThenElse_10222
   [(lam f_headList_10223
      [(lam f_tailList_10224
         [(lam f_nullList_10225
            [(lam f_fstPair_10226
               [(lam f_sndPair_10227
                  [(lam Z_10216
                     (lam ctx_0
                       (force
                         [f_ifThenElse_10222
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_10036 (con integer 0))
                               (lam choose_data_case_10035 (con integer 1))
                               (lam choose_data_case_10034 (con integer 2))
                               (lam choose_data_case_10033 (con integer 3))
                               (lam choose_data_case_10032 (con integer 4))
                               (lam choose_data_case_10031 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_10039
                                (force
                                  [f_ifThenElse_10222
                                    [(builtin equalsInteger)
                                      [f_fstPair_10226 v3_ctx_pair_10039]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_10042
                                         (force
                                           [f_ifThenElse_10222
                                             [f_nullList_10225
                                               v3_ctx_fields_10042]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_231_10044
                                                  [(lam CIP68_TRANSACTION_10045
                                                     (force
                                                       [f_ifThenElse_10222
                                                         [f_nullList_10225
                                                           v3_shape_tail_231_10044]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_233_10047
                                                              [(lam CIP68_REDEEMER_10048
                                                                 (force
                                                                   [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_233_10047]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_235_10050
                                                                    [(lam SCRIPT_INFO_10051
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_235_10050]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    CIP68_TRANSACTION_10045
                                                                    (lam choose_data_case_10058
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10057
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10056
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10055
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10054
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10053
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_10061
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10226
                                                                    v3_txinfo_pair_10061]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_10064
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_txinfo_fields_10064]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_156_10066
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_156_10066]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_158_10068
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_158_10068]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_160_10070
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_160_10070]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_162_10072
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_162_10072]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_164_10074
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_164_10074]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_166_10076
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_166_10076]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_168_10078
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_168_10078]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_170_10080
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_170_10080]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_172_10082
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_172_10082]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_174_10084
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_174_10084]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_176_10086
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_176_10086]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_178_10088
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_178_10088]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_180_10090
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_180_10090]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_182_10092
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_182_10092]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_184_10094
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_184_10094]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_184_10094]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_10051
                                                                    (lam choose_data_case_10103
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10102
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10101
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10100
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10099
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10098
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_pair_10106
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10226
                                                                    v3_mint_pair_10106]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_fields_10109
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_mint_fields_10109]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_140_10111
                                                                    [(lam v3_mint_currency_data_10112
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    v3_shape_tail_140_10111]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_mint_currency_data_10112
                                                                    (lam choose_data_case_10119
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10118
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10117
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10116
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10115
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10114
                                                                    (con integer 5))]
                                                                    (con integer 4)]
                                                                    (delay
                                                                    [(lam v3_mint_currency_roundtrip_10123
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsData)
                                                                    v3_mint_currency_data_10112
                                                                    v3_mint_currency_roundtrip_10123]
                                                                    (delay
                                                                    [(lam link_fields_cached_cip68_redeemer_1_10127
                                                                    [(lam WS_REF_NAME_10131
                                                                    [(lam WS_USER_NAME_10135
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsInteger)
                                                                    [Z_10216
                                                                    (lam lookup_self_58_10143
                                                                    (lam lookup_lst_59_10144
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    lookup_lst_59_10144]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_61_10146
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_10226
                                                                    lookup_head_p_61_10146]
                                                                    v3_mint_currency_roundtrip_10123]
                                                                    (delay
                                                                    [Z_10216
                                                                    (lam lookup_self_43_10152
                                                                    (lam lookup_lst_44_10153
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    lookup_lst_44_10153]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_46_10155
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_10226
                                                                    lookup_head_p_46_10155]
                                                                    [(builtin bData)
                                                                    WS_REF_NAME_10131]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_10227
                                                                    lookup_head_p_46_10155]])
                                                                    (delay
                                                                    [lookup_self_43_10152
                                                                    [f_tailList_10224
                                                                    lookup_lst_44_10153]])]))
                                                                    [f_headList_10223
                                                                    lookup_lst_44_10153]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_10227
                                                                    lookup_head_p_61_10146]]])
                                                                    (delay
                                                                    [lookup_self_58_10143
                                                                    [f_tailList_10224
                                                                    lookup_lst_59_10144]])]))
                                                                    [f_headList_10223
                                                                    lookup_lst_59_10144]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_10223
                                                                    [f_tailList_10224
                                                                    [f_tailList_10224
                                                                    [f_tailList_10224
                                                                    [f_tailList_10224
                                                                    v3_txinfo_fields_10064]]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsInteger)
                                                                    [Z_10216
                                                                    (lam lookup_self_115_10182
                                                                    (lam lookup_lst_116_10183
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    lookup_lst_116_10183]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_118_10185
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_10226
                                                                    lookup_head_p_118_10185]
                                                                    v3_mint_currency_roundtrip_10123]
                                                                    (delay
                                                                    [Z_10216
                                                                    (lam lookup_self_100_10191
                                                                    (lam lookup_lst_101_10192
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [f_nullList_10225
                                                                    lookup_lst_101_10192]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_103_10194
                                                                    (force
                                                                    [f_ifThenElse_10222
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_10226
                                                                    lookup_head_p_103_10194]
                                                                    [(builtin bData)
                                                                    WS_USER_NAME_10135]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_10227
                                                                    lookup_head_p_103_10194]])
                                                                    (delay
                                                                    [lookup_self_100_10191
                                                                    [f_tailList_10224
                                                                    lookup_lst_101_10192]])]))
                                                                    [f_headList_10223
                                                                    lookup_lst_101_10192]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_10227
                                                                    lookup_head_p_118_10185]]])
                                                                    (delay
                                                                    [lookup_self_115_10182
                                                                    [f_tailList_10224
                                                                    lookup_lst_116_10183]])]))
                                                                    [f_headList_10223
                                                                    lookup_lst_116_10183]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_10223
                                                                    [f_tailList_10224
                                                                    [f_tailList_10224
                                                                    [f_tailList_10224
                                                                    [f_tailList_10224
                                                                    v3_txinfo_fields_10064]]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #000de140)
                                                                    [(builtin unBData)
                                                                    [f_headList_10223
                                                                    link_fields_cached_cip68_redeemer_1_10127]]]])
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #000643b0)
                                                                    [(builtin unBData)
                                                                    [f_headList_10223
                                                                    link_fields_cached_cip68_redeemer_1_10127]]]])
                                                                    [f_sndPair_10227
                                                                    [(builtin unConstrData)
                                                                    CIP68_REDEEMER_10048]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin bData)
                                                                    [(builtin unBData)
                                                                    v3_mint_currency_data_10112]]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10223
                                                                    v3_mint_fields_10109]])
                                                                    [f_tailList_10224
                                                                    v3_mint_fields_10109]])]))
                                                                    [f_sndPair_10227
                                                                    v3_mint_pair_10106]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_10051]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_182_10092]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_180_10090]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_178_10088]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_176_10086]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_174_10084]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_172_10082]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_170_10080]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_168_10078]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_166_10076]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_164_10074]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_162_10072]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_160_10070]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_158_10068]])]))
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_156_10066]])]))
                                                                    [f_tailList_10224
                                                                    v3_txinfo_fields_10064]])]))
                                                                    [f_sndPair_10227
                                                                    v3_txinfo_pair_10061]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    CIP68_TRANSACTION_10045]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10223
                                                                    v3_shape_tail_233_10047]])
                                                                    [f_tailList_10224
                                                                    v3_shape_tail_233_10047]])]))
                                                                [f_headList_10223
                                                                  v3_shape_tail_231_10044]])
                                                             [f_tailList_10224
                                                               v3_shape_tail_231_10044]])]))
                                                    [f_headList_10223
                                                      v3_ctx_fields_10042]])
                                                 [f_tailList_10224
                                                   v3_ctx_fields_10042]])]))
                                        [f_sndPair_10227 v3_ctx_pair_10039]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_10217
                      [(lam x_10218
                         [f_10217 (lam v_10219 [x_10218 x_10218 v_10219])])
                        (lam x_10220
                          [f_10217 (lam v_10221 [x_10220 x_10220 v_10221])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])