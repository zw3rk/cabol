(program 1.1.0
[(lam f_ifThenElse_18336
   [(lam f_headList_18337
      [(lam f_tailList_18338
         [(lam f_nullList_18339
            [(lam f_fstPair_18340
               [(lam f_sndPair_18341
                  [(lam Z_18330
                     (lam ctx_0
                       (force
                         [f_ifThenElse_18336
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_18092 (con integer 0))
                               (lam choose_data_case_18091 (con integer 1))
                               (lam choose_data_case_18090 (con integer 2))
                               (lam choose_data_case_18089 (con integer 3))
                               (lam choose_data_case_18088 (con integer 4))
                               (lam choose_data_case_18087 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_18095
                                (force
                                  [f_ifThenElse_18336
                                    [(builtin equalsInteger)
                                      [f_fstPair_18340 v3_ctx_pair_18095]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_18098
                                         (force
                                           [f_ifThenElse_18336
                                             [f_nullList_18339
                                               v3_ctx_fields_18098]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_261_18100
                                                  [(lam SCRIPT_TRANSACTION_18101
                                                     (force
                                                       [f_ifThenElse_18336
                                                         [f_nullList_18339
                                                           v3_shape_tail_261_18100]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_263_18103
                                                              [(lam HTLC_REDEEMER_18104
                                                                 (force
                                                                   [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_263_18103]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_265_18106
                                                                    [(lam SCRIPT_INFO_18107
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_265_18106]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_TRANSACTION_18101
                                                                    (lam choose_data_case_18114
                                                                    (con integer 0))
                                                                    (lam choose_data_case_18113
                                                                    (con integer 1))
                                                                    (lam choose_data_case_18112
                                                                    (con integer 2))
                                                                    (lam choose_data_case_18111
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18110
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18109
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_18117
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_18340
                                                                    v3_txinfo_pair_18117]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_18120
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_txinfo_fields_18120]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_186_18122
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_186_18122]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_188_18124
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_188_18124]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_190_18126
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_190_18126]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_192_18128
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_192_18128]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_194_18130
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_194_18130]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_196_18132
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_196_18132]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_198_18134
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_198_18134]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_200_18136
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_200_18136]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_202_18138
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_202_18138]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_204_18140
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_204_18140]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_206_18142
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_206_18142]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_208_18144
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_208_18144]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_210_18146
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_210_18146]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_212_18148
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_212_18148]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_214_18150
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_214_18150]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_214_18150]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_18107
                                                                    (lam choose_data_case_18159
                                                                    (con integer 0))
                                                                    (lam choose_data_case_18158
                                                                    (con integer 1))
                                                                    (lam choose_data_case_18157
                                                                    (con integer 2))
                                                                    (lam choose_data_case_18156
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18155
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18154
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_18162
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_18340
                                                                    v3_si_pair_18162]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_18165
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_si_fields_18165]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_165_18167
                                                                    [(lam CURRENT_SPENDING_UTXO_18168
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_165_18167]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_167_18170
                                                                    [(lam v3_maybeDatum_18171
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_167_18170]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_18171
                                                                    (lam choose_data_case_18178
                                                                    (con integer 0))
                                                                    (lam choose_data_case_18177
                                                                    (con integer 1))
                                                                    (lam choose_data_case_18176
                                                                    (con integer 2))
                                                                    (lam choose_data_case_18175
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18174
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18173
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_18181
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_18340
                                                                    v3_md_pair_18181]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_18184
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_md_fields_18184]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_149_18186
                                                                    [(lam HTLC_DATUM_18187
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    v3_shape_tail_149_18186]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_18337
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    HTLC_REDEEMER_18104]]]]
                                                                    (con bytestring #434c41494d)]
                                                                    (delay
                                                                    [(lam carg_uw_95_18293
                                                                    [(lam link_fields_cached_htlc_datum_99_18297
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha2_256)
                                                                    carg_uw_95_18293]
                                                                    [(builtin unBData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    link_fields_cached_htlc_datum_99_18297]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [Z_18330
                                                                    (lam contains_rec_18312
                                                                    (lam elem_18313
                                                                    (lam lst_18314
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    lst_18314]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsData)
                                                                    elem_18313
                                                                    [f_headList_18337
                                                                    lst_18314]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_18312
                                                                    elem_18313
                                                                    [f_tailList_18338
                                                                    lst_18314]])]))]))))
                                                                    [f_headList_18337
                                                                    link_fields_cached_htlc_datum_99_18297]
                                                                    [(builtin unListData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_18101]]]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    HTLC_DATUM_18187]]])
                                                                    [(builtin unBData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    HTLC_REDEEMER_18104]]]]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_18337
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    HTLC_REDEEMER_18104]]]]
                                                                    (con bytestring #524546554e44)]
                                                                    (delay
                                                                    [(lam link_fields_cached_htlc_datum_1_18191
                                                                    [(lam time_lb_fields_18206
                                                                    [(lam time_range_start_18211
                                                                    [(lam time_lb_cl_data_18213
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    time_lb_cl_data_18213
                                                                    (lam choose_data_case_18219
                                                                    (con bool True))
                                                                    (lam choose_data_case_18218
                                                                    (con bool False))
                                                                    (lam choose_data_case_18217
                                                                    (con bool False))
                                                                    (lam choose_data_case_18216
                                                                    (con bool False))
                                                                    (lam choose_data_case_18215
                                                                    (con bool False))
                                                                    (lam choose_data_case_18214
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_lb_cl_pair_18221
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    [f_sndPair_18341
                                                                    time_lb_cl_pair_18221]]
                                                                    (delay
                                                                    [(lam time_lb_cl_tag_18222
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_18222
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    link_fields_cached_htlc_datum_1_18191]]]]]
                                                                    time_range_start_18211]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [Z_18330
                                                                    (lam contains_rec_18281
                                                                    (lam elem_18282
                                                                    (lam lst_18283
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    lst_18283]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsData)
                                                                    elem_18282
                                                                    [f_headList_18337
                                                                    lst_18283]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_18281
                                                                    elem_18282
                                                                    [f_tailList_18338
                                                                    lst_18283]])]))]))))
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    link_fields_cached_htlc_datum_1_18191]]
                                                                    [(builtin unListData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_18101]]]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_18222
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    link_fields_cached_htlc_datum_1_18191]]]]]
                                                                    [(builtin addInteger)
                                                                    time_range_start_18211
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [Z_18330
                                                                    (lam contains_rec_18250
                                                                    (lam elem_18251
                                                                    (lam lst_18252
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [f_nullList_18339
                                                                    lst_18252]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18336
                                                                    [(builtin equalsData)
                                                                    elem_18251
                                                                    [f_headList_18337
                                                                    lst_18252]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_18250
                                                                    elem_18251
                                                                    [f_tailList_18338
                                                                    lst_18252]])]))]))))
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    link_fields_cached_htlc_datum_1_18191]]
                                                                    [(builtin unListData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_18101]]]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_18340
                                                                    time_lb_cl_pair_18221]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_lb_cl_data_18213]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    time_lb_fields_18206]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_18337
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18337
                                                                    time_lb_fields_18206]]]]]])
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18337
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18337
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_tailList_18338
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_18101]]]]]]]]]]]]]]]])
                                                                    [f_sndPair_18341
                                                                    [(builtin unConstrData)
                                                                    HTLC_DATUM_18187]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18337
                                                                    v3_md_fields_18184]])
                                                                    [f_tailList_18338
                                                                    v3_md_fields_18184]])]))
                                                                    [f_sndPair_18341
                                                                    v3_md_pair_18181]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_18171]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18337
                                                                    v3_shape_tail_165_18167]])
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_165_18167]])]))
                                                                    [f_headList_18337
                                                                    v3_si_fields_18165]])
                                                                    [f_tailList_18338
                                                                    v3_si_fields_18165]])]))
                                                                    [f_sndPair_18341
                                                                    v3_si_pair_18162]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_18107]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_212_18148]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_210_18146]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_208_18144]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_206_18142]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_204_18140]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_202_18138]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_200_18136]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_198_18134]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_196_18132]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_194_18130]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_192_18128]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_190_18126]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_188_18124]])]))
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_186_18122]])]))
                                                                    [f_tailList_18338
                                                                    v3_txinfo_fields_18120]])]))
                                                                    [f_sndPair_18341
                                                                    v3_txinfo_pair_18117]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_18101]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18337
                                                                    v3_shape_tail_263_18103]])
                                                                    [f_tailList_18338
                                                                    v3_shape_tail_263_18103]])]))
                                                                [f_headList_18337
                                                                  v3_shape_tail_261_18100]])
                                                             [f_tailList_18338
                                                               v3_shape_tail_261_18100]])]))
                                                    [f_headList_18337
                                                      v3_ctx_fields_18098]])
                                                 [f_tailList_18338
                                                   v3_ctx_fields_18098]])]))
                                        [f_sndPair_18341 v3_ctx_pair_18095]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_18331
                      [(lam x_18332
                         [f_18331 (lam v_18333 [x_18332 x_18332 v_18333])])
                        (lam x_18334
                          [f_18331 (lam v_18335 [x_18334 x_18334 v_18335])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])