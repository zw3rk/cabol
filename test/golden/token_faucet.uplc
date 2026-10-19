(program 1.1.0
[(lam f_ifThenElse_31400
   [(lam f_headList_31401
      [(lam f_tailList_31402
         [(lam f_nullList_31403
            [(lam f_fstPair_31404
               [(lam f_sndPair_31405
                  [(lam Z_31394
                     (lam ctx_0
                       (force
                         [f_ifThenElse_31400
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_31071 (con integer 0))
                               (lam choose_data_case_31070 (con integer 1))
                               (lam choose_data_case_31069 (con integer 2))
                               (lam choose_data_case_31068 (con integer 3))
                               (lam choose_data_case_31067 (con integer 4))
                               (lam choose_data_case_31066 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_31074
                                (force
                                  [f_ifThenElse_31400
                                    [(builtin equalsInteger)
                                      [f_fstPair_31404 v3_ctx_pair_31074]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_31077
                                         (force
                                           [f_ifThenElse_31400
                                             [f_nullList_31403
                                               v3_ctx_fields_31077]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_325_31079
                                                  [(lam SCRIPT_TRANSACTION_31080
                                                     (force
                                                       [f_ifThenElse_31400
                                                         [f_nullList_31403
                                                           v3_shape_tail_325_31079]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_327_31082
                                                              [(lam FAUCET_REDEEMER_31083
                                                                 (force
                                                                   [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_327_31082]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_329_31085
                                                                    [(lam SCRIPT_INFO_31086
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_329_31085]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_TRANSACTION_31080
                                                                    (lam choose_data_case_31093
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31092
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31091
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31090
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31089
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31088
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_31096
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31404
                                                                    v3_txinfo_pair_31096]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_31099
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_txinfo_fields_31099]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_250_31101
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_250_31101]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_252_31103
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_252_31103]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_254_31105
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_254_31105]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_256_31107
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_256_31107]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_258_31109
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_258_31109]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_260_31111
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_260_31111]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_262_31113
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_262_31113]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_264_31115
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_264_31115]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_266_31117
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_266_31117]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_268_31119
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_268_31119]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_270_31121
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_270_31121]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_272_31123
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_272_31123]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_274_31125
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_274_31125]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_276_31127
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_276_31127]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_278_31129
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_278_31129]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_278_31129]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_31086
                                                                    (lam choose_data_case_31138
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31137
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31136
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31135
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31134
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31133
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_31141
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31404
                                                                    v3_si_pair_31141]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_31144
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_si_fields_31144]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_229_31146
                                                                    [(lam CURRENT_SPENDING_UTXO_31147
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_229_31146]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_231_31149
                                                                    [(lam v3_maybeDatum_31150
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_231_31149]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_31150
                                                                    (lam choose_data_case_31157
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31156
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31155
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31154
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31153
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31152
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_31160
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31404
                                                                    v3_md_pair_31160]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_31163
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_md_fields_31163]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_213_31165
                                                                    [(lam FAUCET_DATUM_31166
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    v3_shape_tail_213_31165]
                                                                    (delay
                                                                    [(lam link_fields_cached_faucet_redeemer_1_31170
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [Z_31394
                                                                    (lam contains_rec_31183
                                                                    (lam elem_31184
                                                                    (lam lst_31185
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    lst_31185]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsData)
                                                                    elem_31184
                                                                    [f_headList_31401
                                                                    lst_31185]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_31183
                                                                    elem_31184
                                                                    [f_tailList_31402
                                                                    lst_31185]])]))]))))
                                                                    [f_headList_31401
                                                                    link_fields_cached_faucet_redeemer_1_31170]
                                                                    [(builtin unListData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    v3_txinfo_fields_31099]]]]]]]]]]]
                                                                    (delay
                                                                    [(lam link_fields_cached_faucet_datum_33_31194
                                                                    [(lam WS_NEXT_CLAIM_TIME_31205
                                                                    [(lam time_lb_fields_31218
                                                                    [(lam time_range_start_31223
                                                                    [(lam time_lb_cl_data_31225
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    time_lb_cl_data_31225
                                                                    (lam choose_data_case_31231
                                                                    (con bool True))
                                                                    (lam choose_data_case_31230
                                                                    (con bool False))
                                                                    (lam choose_data_case_31229
                                                                    (con bool False))
                                                                    (lam choose_data_case_31228
                                                                    (con bool False))
                                                                    (lam choose_data_case_31227
                                                                    (con bool False))
                                                                    (lam choose_data_case_31226
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_lb_cl_pair_31233
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    [f_sndPair_31405
                                                                    time_lb_cl_pair_31233]]
                                                                    (delay
                                                                    [(lam time_lb_cl_tag_31234
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_31234
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin lessThanInteger)
                                                                    WS_NEXT_CLAIM_TIME_31205
                                                                    time_range_start_31223]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin lessThanInteger)
                                                                    [(lam vpp_pkh_b_114_31319
                                                                    [Z_31394
                                                                    (lam vpp_self_110_31328
                                                                    (lam vpp_lst_111_31329
                                                                    (lam vpp_acc_112_31330
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    vpp_lst_111_31329]
                                                                    (delay
                                                                    vpp_acc_112_31330)
                                                                    (delay
                                                                    [(lam vpp_oflds_118_31334
                                                                    [(lam vpp_cpair_122_31339
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31404
                                                                    vpp_cpair_122_31339]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsData)
                                                                    [f_headList_31401
                                                                    [f_sndPair_31405
                                                                    vpp_cpair_122_31339]]
                                                                    vpp_pkh_b_114_31319]
                                                                    (delay
                                                                    [vpp_self_110_31328
                                                                    [f_tailList_31402
                                                                    vpp_lst_111_31329]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_112_31330
                                                                    [Z_31394
                                                                    (lam lookup_self_162_31350
                                                                    (lam lookup_lst_163_31351
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    lookup_lst_163_31351]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_165_31353
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_31404
                                                                    lookup_head_p_165_31353]
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]
                                                                    (delay
                                                                    [Z_31394
                                                                    (lam lookup_self_147_31359
                                                                    (lam lookup_lst_148_31360
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    lookup_lst_148_31360]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_150_31362
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_31404
                                                                    lookup_head_p_150_31362]
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_31405
                                                                    lookup_head_p_150_31362]])
                                                                    (delay
                                                                    [lookup_self_147_31359
                                                                    [f_tailList_31402
                                                                    lookup_lst_148_31360]])]))
                                                                    [f_headList_31401
                                                                    lookup_lst_148_31360]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_31405
                                                                    lookup_head_p_165_31353]]])
                                                                    (delay
                                                                    [lookup_self_162_31350
                                                                    [f_tailList_31402
                                                                    lookup_lst_163_31351]])]))
                                                                    [f_headList_31401
                                                                    lookup_lst_163_31351]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    vpp_oflds_118_31334]]]]]])
                                                                    (delay
                                                                    [vpp_self_110_31328
                                                                    [f_tailList_31402
                                                                    vpp_lst_111_31329]
                                                                    vpp_acc_112_31330])]))
                                                                    (delay
                                                                    [vpp_self_110_31328
                                                                    [f_tailList_31402
                                                                    vpp_lst_111_31329]
                                                                    vpp_acc_112_31330])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    vpp_oflds_118_31334]]]]]])
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    vpp_lst_111_31329]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    v3_txinfo_fields_31099]]]]
                                                                    (con integer 0)])
                                                                    [f_headList_31401
                                                                    link_fields_cached_faucet_redeemer_1_31170]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31401
                                                                    link_fields_cached_faucet_datum_33_31194]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_31234
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin lessThanInteger)
                                                                    WS_NEXT_CLAIM_TIME_31205
                                                                    [(builtin addInteger)
                                                                    time_range_start_31223
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin lessThanInteger)
                                                                    [(lam vpp_pkh_b_114_31242
                                                                    [Z_31394
                                                                    (lam vpp_self_110_31251
                                                                    (lam vpp_lst_111_31252
                                                                    (lam vpp_acc_112_31253
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    vpp_lst_111_31252]
                                                                    (delay
                                                                    vpp_acc_112_31253)
                                                                    (delay
                                                                    [(lam vpp_oflds_118_31257
                                                                    [(lam vpp_cpair_122_31262
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_31404
                                                                    vpp_cpair_122_31262]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsData)
                                                                    [f_headList_31401
                                                                    [f_sndPair_31405
                                                                    vpp_cpair_122_31262]]
                                                                    vpp_pkh_b_114_31242]
                                                                    (delay
                                                                    [vpp_self_110_31251
                                                                    [f_tailList_31402
                                                                    vpp_lst_111_31252]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_112_31253
                                                                    [Z_31394
                                                                    (lam lookup_self_162_31273
                                                                    (lam lookup_lst_163_31274
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    lookup_lst_163_31274]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_165_31276
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_31404
                                                                    lookup_head_p_165_31276]
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]
                                                                    (delay
                                                                    [Z_31394
                                                                    (lam lookup_self_147_31282
                                                                    (lam lookup_lst_148_31283
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [f_nullList_31403
                                                                    lookup_lst_148_31283]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_150_31285
                                                                    (force
                                                                    [f_ifThenElse_31400
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_31404
                                                                    lookup_head_p_150_31285]
                                                                    [(builtin bData)
                                                                    (con bytestring #)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_31405
                                                                    lookup_head_p_150_31285]])
                                                                    (delay
                                                                    [lookup_self_147_31282
                                                                    [f_tailList_31402
                                                                    lookup_lst_148_31283]])]))
                                                                    [f_headList_31401
                                                                    lookup_lst_148_31283]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_31405
                                                                    lookup_head_p_165_31276]]])
                                                                    (delay
                                                                    [lookup_self_162_31273
                                                                    [f_tailList_31402
                                                                    lookup_lst_163_31274]])]))
                                                                    [f_headList_31401
                                                                    lookup_lst_163_31274]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    vpp_oflds_118_31257]]]]]])
                                                                    (delay
                                                                    [vpp_self_110_31251
                                                                    [f_tailList_31402
                                                                    vpp_lst_111_31252]
                                                                    vpp_acc_112_31253])]))
                                                                    (delay
                                                                    [vpp_self_110_31251
                                                                    [f_tailList_31402
                                                                    vpp_lst_111_31252]
                                                                    vpp_acc_112_31253])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    vpp_oflds_118_31257]]]]]])
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    vpp_lst_111_31252]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    v3_txinfo_fields_31099]]]]
                                                                    (con integer 0)])
                                                                    [f_headList_31401
                                                                    link_fields_cached_faucet_redeemer_1_31170]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31401
                                                                    link_fields_cached_faucet_datum_33_31194]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_31404
                                                                    time_lb_cl_pair_31233]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_lb_cl_data_31225]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    time_lb_fields_31218]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_31401
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    time_lb_fields_31218]]]]]])
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    v3_txinfo_fields_31099]]]]]]]]]]]]]])
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    [f_tailList_31402
                                                                    link_fields_cached_faucet_datum_33_31194]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_31401
                                                                    [f_tailList_31402
                                                                    link_fields_cached_faucet_datum_33_31194]]]]])
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    FAUCET_DATUM_31166]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_31405
                                                                    [(builtin unConstrData)
                                                                    FAUCET_REDEEMER_31083]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31401
                                                                    v3_md_fields_31163]])
                                                                    [f_tailList_31402
                                                                    v3_md_fields_31163]])]))
                                                                    [f_sndPair_31405
                                                                    v3_md_pair_31160]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_31150]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31401
                                                                    v3_shape_tail_229_31146]])
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_229_31146]])]))
                                                                    [f_headList_31401
                                                                    v3_si_fields_31144]])
                                                                    [f_tailList_31402
                                                                    v3_si_fields_31144]])]))
                                                                    [f_sndPair_31405
                                                                    v3_si_pair_31141]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_31086]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_276_31127]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_274_31125]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_272_31123]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_270_31121]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_268_31119]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_266_31117]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_264_31115]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_262_31113]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_260_31111]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_258_31109]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_256_31107]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_254_31105]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_252_31103]])]))
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_250_31101]])]))
                                                                    [f_tailList_31402
                                                                    v3_txinfo_fields_31099]])]))
                                                                    [f_sndPair_31405
                                                                    v3_txinfo_pair_31096]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_31080]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_31401
                                                                    v3_shape_tail_327_31082]])
                                                                    [f_tailList_31402
                                                                    v3_shape_tail_327_31082]])]))
                                                                [f_headList_31401
                                                                  v3_shape_tail_325_31079]])
                                                             [f_tailList_31402
                                                               v3_shape_tail_325_31079]])]))
                                                    [f_headList_31401
                                                      v3_ctx_fields_31077]])
                                                 [f_tailList_31402
                                                   v3_ctx_fields_31077]])]))
                                        [f_sndPair_31405 v3_ctx_pair_31074]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_31395
                      [(lam x_31396
                         [f_31395 (lam v_31397 [x_31396 x_31396 v_31397])])
                        (lam x_31398
                          [f_31395 (lam v_31399 [x_31398 x_31398 v_31399])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])