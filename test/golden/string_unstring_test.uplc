(program 1.1.0
[(lam f_ifThenElse_6241
   [(lam f_headList_6242
      [(lam f_tailList_6243
         [(lam f_nullList_6244
            [(lam f_fstPair_6245
               [(lam f_sndPair_6246
                  (lam ctx_0
                    (force
                      [f_ifThenElse_6241
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_6117 (con integer 0))
                            (lam choose_data_case_6116 (con integer 1))
                            (lam choose_data_case_6115 (con integer 2))
                            (lam choose_data_case_6114 (con integer 3))
                            (lam choose_data_case_6113 (con integer 4))
                            (lam choose_data_case_6112 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_6120
                             (force
                               [f_ifThenElse_6241
                                 [(builtin equalsInteger)
                                   [f_fstPair_6245 v3_ctx_pair_6120]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_6123
                                      (force
                                        [f_ifThenElse_6241
                                          [f_nullList_6244 v3_ctx_fields_6123]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_154_6125
                                               [(lam D_TRANSACTION_6126
                                                  (force
                                                    [f_ifThenElse_6241
                                                      [f_nullList_6244
                                                        v3_shape_tail_154_6125]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_156_6128
                                                           [(lam D_REDEEMER_6129
                                                              (force
                                                                [f_ifThenElse_6241
                                                                  [f_nullList_6244
                                                                    v3_shape_tail_156_6128]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_158_6131
                                                                    [(lam SCRIPT_INFO_6132
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_158_6131]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_6126
                                                                    (lam choose_data_case_6139
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6138
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6137
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6136
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6135
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6134
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_6142
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6245
                                                                    v3_txinfo_pair_6142]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_6145
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_txinfo_fields_6145]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_6147
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_79_6147]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_6149
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_81_6149]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_6151
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_83_6151]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_6153
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_85_6153]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_6155
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_87_6155]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_6157
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_89_6157]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_6159
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_91_6159]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_6161
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_93_6161]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_95_6163
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_95_6163]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_97_6165
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_97_6165]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_99_6167
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_99_6167]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_101_6169
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_101_6169]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_103_6171
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_103_6171]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_105_6173
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_105_6173]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_107_6175
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_107_6175]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_107_6175]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_6132
                                                                    (lam choose_data_case_6184
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6183
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6182
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6181
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6180
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6179
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_6187
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6245
                                                                    v3_si_pair_6187]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_6190
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_si_fields_6190]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_58_6192
                                                                    [(lam CURRENT_SPENDING_UTXO_6193
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_58_6192]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_60_6195
                                                                    [(lam v3_maybeDatum_6196
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_60_6195]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_6196
                                                                    (lam choose_data_case_6203
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6202
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6201
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6200
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6199
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6198
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_6206
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6245
                                                                    v3_md_pair_6206]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_6209
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_md_fields_6209]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_42_6211
                                                                    [(lam D_DATUM_6212
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [f_nullList_6244
                                                                    v3_shape_tail_42_6211]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin lessThanInteger)
                                                                    [(lam f_6226
                                                                    [(lam x_6229
                                                                    [f_6226
                                                                    (lam v_6230
                                                                    [x_6229
                                                                    x_6229
                                                                    v_6230])])
                                                                    (lam x_6227
                                                                    [f_6226
                                                                    (lam v_6228
                                                                    [x_6227
                                                                    x_6227
                                                                    v_6228])])])
                                                                    (lam self_6219
                                                                    (lam pos_10_6220
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #6162637c78797a)]
                                                                    [(builtin addInteger)
                                                                    pos_10_6220
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]]]
                                                                    (delay
                                                                    (con integer -1))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6241
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sliceByteString)
                                                                    pos_10_6220
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]
                                                                    (con bytestring #6162637c78797a)]
                                                                    (con bytestring #7c)]
                                                                    (delay
                                                                    pos_10_6220)
                                                                    (delay
                                                                    [self_6219
                                                                    [(builtin addInteger)
                                                                    pos_10_6220
                                                                    (con integer 1)]])]))])))
                                                                    (con integer 0)]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6242
                                                                    v3_md_fields_6209]])
                                                                    [f_tailList_6243
                                                                    v3_md_fields_6209]])]))
                                                                    [f_sndPair_6246
                                                                    v3_md_pair_6206]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_6196]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6242
                                                                    v3_shape_tail_58_6192]])
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_58_6192]])]))
                                                                    [f_headList_6242
                                                                    v3_si_fields_6190]])
                                                                    [f_tailList_6243
                                                                    v3_si_fields_6190]])]))
                                                                    [f_sndPair_6246
                                                                    v3_si_pair_6187]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_6132]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_105_6173]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_103_6171]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_101_6169]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_99_6167]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_97_6165]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_95_6163]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_93_6161]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_91_6159]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_89_6157]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_87_6155]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_85_6153]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_83_6151]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_81_6149]])]))
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_79_6147]])]))
                                                                    [f_tailList_6243
                                                                    v3_txinfo_fields_6145]])]))
                                                                    [f_sndPair_6246
                                                                    v3_txinfo_pair_6142]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_6126]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6242
                                                                    v3_shape_tail_156_6128]])
                                                                    [f_tailList_6243
                                                                    v3_shape_tail_156_6128]])]))
                                                             [f_headList_6242
                                                               v3_shape_tail_154_6125]])
                                                          [f_tailList_6243
                                                            v3_shape_tail_154_6125]])]))
                                                 [f_headList_6242
                                                   v3_ctx_fields_6123]])
                                              [f_tailList_6243
                                                v3_ctx_fields_6123]])]))
                                     [f_sndPair_6246 v3_ctx_pair_6120]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])