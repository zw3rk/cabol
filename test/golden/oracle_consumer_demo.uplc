(program 1.1.0
[(lam f_ifThenElse_11253
   [(lam f_headList_11254
      [(lam f_tailList_11255
         [(lam f_nullList_11256
            [(lam f_fstPair_11257
               [(lam f_sndPair_11258
                  [(lam Z_11247
                     (lam ctx_0
                       (force
                         [f_ifThenElse_11253
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_11079 (con integer 0))
                               (lam choose_data_case_11078 (con integer 1))
                               (lam choose_data_case_11077 (con integer 2))
                               (lam choose_data_case_11076 (con integer 3))
                               (lam choose_data_case_11075 (con integer 4))
                               (lam choose_data_case_11074 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_11082
                                (force
                                  [f_ifThenElse_11253
                                    [(builtin equalsInteger)
                                      [f_fstPair_11257 v3_ctx_pair_11082]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_11085
                                         (force
                                           [f_ifThenElse_11253
                                             [f_nullList_11256
                                               v3_ctx_fields_11085]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_225_11087
                                                  [(lam LOCK_TRANSACTION_11088
                                                     (force
                                                       [f_ifThenElse_11253
                                                         [f_nullList_11256
                                                           v3_shape_tail_225_11087]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_227_11090
                                                              [(lam LOCK_REDEEMER_11091
                                                                 (force
                                                                   [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_227_11090]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_229_11093
                                                                    [(lam SCRIPT_INFO_11094
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_229_11093]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    LOCK_TRANSACTION_11088
                                                                    (lam choose_data_case_11101
                                                                    (con integer 0))
                                                                    (lam choose_data_case_11100
                                                                    (con integer 1))
                                                                    (lam choose_data_case_11099
                                                                    (con integer 2))
                                                                    (lam choose_data_case_11098
                                                                    (con integer 3))
                                                                    (lam choose_data_case_11097
                                                                    (con integer 4))
                                                                    (lam choose_data_case_11096
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_11104
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11257
                                                                    v3_txinfo_pair_11104]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_11107
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_txinfo_fields_11107]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_150_11109
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_150_11109]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_152_11111
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_152_11111]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_154_11113
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_154_11113]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_156_11115
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_156_11115]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_158_11117
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_158_11117]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_160_11119
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_160_11119]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_162_11121
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_162_11121]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_164_11123
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_164_11123]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_166_11125
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_166_11125]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_168_11127
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_168_11127]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_170_11129
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_170_11129]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_172_11131
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_172_11131]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_174_11133
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_174_11133]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_176_11135
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_176_11135]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_178_11137
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_178_11137]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_178_11137]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_11094
                                                                    (lam choose_data_case_11146
                                                                    (con integer 0))
                                                                    (lam choose_data_case_11145
                                                                    (con integer 1))
                                                                    (lam choose_data_case_11144
                                                                    (con integer 2))
                                                                    (lam choose_data_case_11143
                                                                    (con integer 3))
                                                                    (lam choose_data_case_11142
                                                                    (con integer 4))
                                                                    (lam choose_data_case_11141
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_11149
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11257
                                                                    v3_si_pair_11149]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_11152
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_si_fields_11152]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_129_11154
                                                                    [(lam CURRENT_SPENDING_UTXO_11155
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_129_11154]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_131_11157
                                                                    [(lam v3_maybeDatum_11158
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_131_11157]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_11158
                                                                    (lam choose_data_case_11165
                                                                    (con integer 0))
                                                                    (lam choose_data_case_11164
                                                                    (con integer 1))
                                                                    (lam choose_data_case_11163
                                                                    (con integer 2))
                                                                    (lam choose_data_case_11162
                                                                    (con integer 3))
                                                                    (lam choose_data_case_11161
                                                                    (con integer 4))
                                                                    (lam choose_data_case_11160
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_11168
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11257
                                                                    v3_md_pair_11168]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_11171
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_md_fields_11171]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_113_11173
                                                                    [(lam LOCK_DATUM_11174
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    v3_shape_tail_113_11173]
                                                                    (delay
                                                                    [Z_11247
                                                                    (lam ri_self_48_11179
                                                                    (lam ri_lst_49_11180
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    ri_lst_49_11180]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ri_to_flds_57_11188
                                                                    [(lam ri_cred_pair_61_11193
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11257
                                                                    ri_cred_pair_61_11193]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_11254
                                                                    [f_sndPair_11258
                                                                    ri_cred_pair_61_11193]]]
                                                                    (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]
                                                                    (delay
                                                                    [(lam ri_dpair_73_11205
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11257
                                                                    ri_dpair_73_11205]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    [(lam PRICE_FEED_11209
                                                                    [(lam link_fields_cached_lock_datum_1_11212
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_11254
                                                                    link_fields_cached_lock_datum_1_11212]]
                                                                    [(builtin unIData)
                                                                    [f_headList_11254
                                                                    [f_tailList_11255
                                                                    [f_sndPair_11258
                                                                    [(builtin unConstrData)
                                                                    PRICE_FEED_11209]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [Z_11247
                                                                    (lam contains_rec_11226
                                                                    (lam elem_11227
                                                                    (lam lst_11228
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [f_nullList_11256
                                                                    lst_11228]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_11253
                                                                    [(builtin equalsData)
                                                                    elem_11227
                                                                    [f_headList_11254
                                                                    lst_11228]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_11226
                                                                    elem_11227
                                                                    [f_tailList_11255
                                                                    lst_11228]])]))]))))
                                                                    [f_headList_11254
                                                                    [f_tailList_11255
                                                                    link_fields_cached_lock_datum_1_11212]]
                                                                    [(builtin unListData)
                                                                    [f_headList_11254
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    v3_txinfo_fields_11107]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_11258
                                                                    [(builtin unConstrData)
                                                                    LOCK_DATUM_11174]]])
                                                                    [f_headList_11254
                                                                    [f_sndPair_11258
                                                                    ri_dpair_73_11205]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11254
                                                                    [f_tailList_11255
                                                                    [f_tailList_11255
                                                                    ri_to_flds_57_11188]]]]])
                                                                    (delay
                                                                    [ri_self_48_11179
                                                                    [f_tailList_11255
                                                                    ri_lst_49_11180]])]))
                                                                    (delay
                                                                    [ri_self_48_11179
                                                                    [f_tailList_11255
                                                                    ri_lst_49_11180]])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11254
                                                                    [f_sndPair_11258
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11254
                                                                    ri_to_flds_57_11188]]]]]])
                                                                    [f_sndPair_11258
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11254
                                                                    [f_tailList_11255
                                                                    [f_sndPair_11258
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11254
                                                                    ri_lst_49_11180]]]]]]]])])))
                                                                    [(builtin unListData)
                                                                    [f_headList_11254
                                                                    [f_tailList_11255
                                                                    v3_txinfo_fields_11107]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11254
                                                                    v3_md_fields_11171]])
                                                                    [f_tailList_11255
                                                                    v3_md_fields_11171]])]))
                                                                    [f_sndPair_11258
                                                                    v3_md_pair_11168]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_11158]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11254
                                                                    v3_shape_tail_129_11154]])
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_129_11154]])]))
                                                                    [f_headList_11254
                                                                    v3_si_fields_11152]])
                                                                    [f_tailList_11255
                                                                    v3_si_fields_11152]])]))
                                                                    [f_sndPair_11258
                                                                    v3_si_pair_11149]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_11094]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_176_11135]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_174_11133]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_172_11131]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_170_11129]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_168_11127]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_166_11125]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_164_11123]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_162_11121]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_160_11119]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_158_11117]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_156_11115]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_154_11113]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_152_11111]])]))
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_150_11109]])]))
                                                                    [f_tailList_11255
                                                                    v3_txinfo_fields_11107]])]))
                                                                    [f_sndPair_11258
                                                                    v3_txinfo_pair_11104]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    LOCK_TRANSACTION_11088]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11254
                                                                    v3_shape_tail_227_11090]])
                                                                    [f_tailList_11255
                                                                    v3_shape_tail_227_11090]])]))
                                                                [f_headList_11254
                                                                  v3_shape_tail_225_11087]])
                                                             [f_tailList_11255
                                                               v3_shape_tail_225_11087]])]))
                                                    [f_headList_11254
                                                      v3_ctx_fields_11085]])
                                                 [f_tailList_11255
                                                   v3_ctx_fields_11085]])]))
                                        [f_sndPair_11258 v3_ctx_pair_11082]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_11248
                      [(lam x_11249
                         [f_11248 (lam v_11250 [x_11249 x_11249 v_11250])])
                        (lam x_11251
                          [f_11248 (lam v_11252 [x_11251 x_11251 v_11252])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])