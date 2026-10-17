(program 1.1.0
[(lam f_ifThenElse_6238
   [(lam f_headList_6239
      [(lam f_tailList_6240
         [(lam f_nullList_6241
            [(lam f_fstPair_6242
               [(lam f_sndPair_6243
                  (lam ctx_0
                    (force
                      [f_ifThenElse_6238
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_6116 (con integer 0))
                            (lam choose_data_case_6115 (con integer 1))
                            (lam choose_data_case_6114 (con integer 2))
                            (lam choose_data_case_6113 (con integer 3))
                            (lam choose_data_case_6112 (con integer 4))
                            (lam choose_data_case_6111 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_6119
                             (force
                               [f_ifThenElse_6238
                                 [(builtin equalsInteger)
                                   [f_fstPair_6242 v3_ctx_pair_6119]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_6122
                                      (force
                                        [f_ifThenElse_6238
                                          [f_nullList_6241 v3_ctx_fields_6122]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_165_6124
                                               [(lam D_TRANSACTION_6125
                                                  (force
                                                    [f_ifThenElse_6238
                                                      [f_nullList_6241
                                                        v3_shape_tail_165_6124]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_167_6127
                                                           [(lam D_REDEEMER_6128
                                                              (force
                                                                [f_ifThenElse_6238
                                                                  [f_nullList_6241
                                                                    v3_shape_tail_167_6127]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_169_6130
                                                                    [(lam SCRIPT_INFO_6131
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_169_6130]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_6125
                                                                    (lam choose_data_case_6138
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6137
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6136
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6135
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6134
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6133
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_6141
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6242
                                                                    v3_txinfo_pair_6141]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_6144
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_txinfo_fields_6144]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_6146
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_90_6146]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_6148
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_92_6148]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_6150
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_94_6150]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_6152
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_96_6152]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_6154
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_98_6154]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_6156
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_100_6156]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_6158
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_102_6158]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_104_6160
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_104_6160]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_106_6162
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_106_6162]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_108_6164
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_108_6164]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_110_6166
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_110_6166]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_112_6168
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_112_6168]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_114_6170
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_114_6170]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_116_6172
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_116_6172]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_118_6174
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_118_6174]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_118_6174]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_6131
                                                                    (lam choose_data_case_6183
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6182
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6181
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6180
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6179
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6178
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_6186
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6242
                                                                    v3_si_pair_6186]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_6189
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_si_fields_6189]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_6191
                                                                    [(lam CURRENT_SPENDING_UTXO_6192
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_69_6191]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_6194
                                                                    [(lam v3_maybeDatum_6195
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_71_6194]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_6195
                                                                    (lam choose_data_case_6202
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6201
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6200
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6199
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6198
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6197
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_6205
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6242
                                                                    v3_md_pair_6205]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_6208
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_md_fields_6208]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_6210
                                                                    [(lam D_DATUM_6211
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [f_nullList_6241
                                                                    v3_shape_tail_53_6210]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6238
                                                                    [(builtin equalsData)
                                                                    [f_headList_6239
                                                                    [f_sndPair_6243
                                                                    [(builtin unConstrData)
                                                                    [f_headList_6239
                                                                    [f_tailList_6240
                                                                    [f_tailList_6240
                                                                    [f_sndPair_6243
                                                                    [(builtin unConstrData)
                                                                    [f_headList_6239
                                                                    [(builtin unListData)
                                                                    [f_headList_6239
                                                                    [f_tailList_6240
                                                                    [f_tailList_6240
                                                                    [f_sndPair_6243
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_6125]]]]]]]]]]]]]]]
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
                                                                    [f_headList_6239
                                                                    v3_md_fields_6208]])
                                                                    [f_tailList_6240
                                                                    v3_md_fields_6208]])]))
                                                                    [f_sndPair_6243
                                                                    v3_md_pair_6205]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_6195]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6239
                                                                    v3_shape_tail_69_6191]])
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_69_6191]])]))
                                                                    [f_headList_6239
                                                                    v3_si_fields_6189]])
                                                                    [f_tailList_6240
                                                                    v3_si_fields_6189]])]))
                                                                    [f_sndPair_6243
                                                                    v3_si_pair_6186]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_6131]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_116_6172]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_114_6170]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_112_6168]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_110_6166]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_108_6164]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_106_6162]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_104_6160]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_102_6158]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_100_6156]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_98_6154]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_96_6152]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_94_6150]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_92_6148]])]))
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_90_6146]])]))
                                                                    [f_tailList_6240
                                                                    v3_txinfo_fields_6144]])]))
                                                                    [f_sndPair_6243
                                                                    v3_txinfo_pair_6141]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_6125]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6239
                                                                    v3_shape_tail_167_6127]])
                                                                    [f_tailList_6240
                                                                    v3_shape_tail_167_6127]])]))
                                                             [f_headList_6239
                                                               v3_shape_tail_165_6124]])
                                                          [f_tailList_6240
                                                            v3_shape_tail_165_6124]])]))
                                                 [f_headList_6239
                                                   v3_ctx_fields_6122]])
                                              [f_tailList_6240
                                                v3_ctx_fields_6122]])]))
                                     [f_sndPair_6243 v3_ctx_pair_6119]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])