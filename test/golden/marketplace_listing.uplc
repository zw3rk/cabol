(program 1.1.0
[(lam f_ifThenElse_32573
   [(lam f_headList_32574
      [(lam f_tailList_32575
         [(lam f_nullList_32576
            [(lam f_fstPair_32577
               [(lam f_sndPair_32578
                  [(lam Z_32567
                     (lam ctx_0
                       (force
                         [f_ifThenElse_32573
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_32166 (con integer 0))
                               (lam choose_data_case_32165 (con integer 1))
                               (lam choose_data_case_32164 (con integer 2))
                               (lam choose_data_case_32163 (con integer 3))
                               (lam choose_data_case_32162 (con integer 4))
                               (lam choose_data_case_32161 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_32169
                                (force
                                  [f_ifThenElse_32573
                                    [(builtin equalsInteger)
                                      [f_fstPair_32577 v3_ctx_pair_32169]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_32172
                                         (force
                                           [f_ifThenElse_32573
                                             [f_nullList_32576
                                               v3_ctx_fields_32172]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_588_32174
                                                  [(lam LISTING_TRANSACTION_32175
                                                     (force
                                                       [f_ifThenElse_32573
                                                         [f_nullList_32576
                                                           v3_shape_tail_588_32174]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_590_32177
                                                              [(lam LISTING_REDEEMER_32178
                                                                 (force
                                                                   [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_590_32177]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_592_32180
                                                                    [(lam SCRIPT_INFO_32181
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_592_32180]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    LISTING_TRANSACTION_32175
                                                                    (lam choose_data_case_32188
                                                                    (con integer 0))
                                                                    (lam choose_data_case_32187
                                                                    (con integer 1))
                                                                    (lam choose_data_case_32186
                                                                    (con integer 2))
                                                                    (lam choose_data_case_32185
                                                                    (con integer 3))
                                                                    (lam choose_data_case_32184
                                                                    (con integer 4))
                                                                    (lam choose_data_case_32183
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_32191
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32577
                                                                    v3_txinfo_pair_32191]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_32194
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_txinfo_fields_32194]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_513_32196
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_513_32196]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_515_32198
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_515_32198]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_517_32200
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_517_32200]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_519_32202
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_519_32202]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_521_32204
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_521_32204]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_523_32206
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_523_32206]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_525_32208
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_525_32208]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_527_32210
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_527_32210]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_529_32212
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_529_32212]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_531_32214
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_531_32214]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_533_32216
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_533_32216]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_535_32218
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_535_32218]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_537_32220
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_537_32220]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_539_32222
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_539_32222]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_541_32224
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_541_32224]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_541_32224]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_32181
                                                                    (lam choose_data_case_32233
                                                                    (con integer 0))
                                                                    (lam choose_data_case_32232
                                                                    (con integer 1))
                                                                    (lam choose_data_case_32231
                                                                    (con integer 2))
                                                                    (lam choose_data_case_32230
                                                                    (con integer 3))
                                                                    (lam choose_data_case_32229
                                                                    (con integer 4))
                                                                    (lam choose_data_case_32228
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_32236
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32577
                                                                    v3_si_pair_32236]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_32239
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_si_fields_32239]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_492_32241
                                                                    [(lam CURRENT_SPENDING_UTXO_32242
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_492_32241]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_494_32244
                                                                    [(lam v3_maybeDatum_32245
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_494_32244]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_32245
                                                                    (lam choose_data_case_32252
                                                                    (con integer 0))
                                                                    (lam choose_data_case_32251
                                                                    (con integer 1))
                                                                    (lam choose_data_case_32250
                                                                    (con integer 2))
                                                                    (lam choose_data_case_32249
                                                                    (con integer 3))
                                                                    (lam choose_data_case_32248
                                                                    (con integer 4))
                                                                    (lam choose_data_case_32247
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_32255
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32577
                                                                    v3_md_pair_32255]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_32258
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_md_fields_32258]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_476_32260
                                                                    [(lam LISTING_DATUM_32261
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    v3_shape_tail_476_32260]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER_32178]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam link_fields_cached_listing_datum_26_32288
                                                                    [(lam WS_PRICE_CACHE_uw_35_32291
                                                                    [(lam WS_ROY_BPS_CACHE_uw_49_32298
                                                                    [(lam WS_MKT_BPS_CACHE_uw_65_32306
                                                                    [(lam WS_ROYALTY_AMT_32310
                                                                    [(lam WS_MARKET_AMT_32314
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin lessThanInteger)
                                                                    [(lam vpp_pkh_b_114_32320
                                                                    [(lam vpp_policy_b_115_32324
                                                                    [(lam vpp_name_b_116_32329
                                                                    [Z_32567
                                                                    (lam vpp_self_110_32334
                                                                    (lam vpp_lst_111_32335
                                                                    (lam vpp_acc_112_32336
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    vpp_lst_111_32335]
                                                                    (delay
                                                                    vpp_acc_112_32336)
                                                                    (delay
                                                                    [(lam vpp_oflds_118_32340
                                                                    [(lam vpp_cpair_122_32345
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32577
                                                                    vpp_cpair_122_32345]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    vpp_cpair_122_32345]]
                                                                    vpp_pkh_b_114_32320]
                                                                    (delay
                                                                    [vpp_self_110_32334
                                                                    [f_tailList_32575
                                                                    vpp_lst_111_32335]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_112_32336
                                                                    [Z_32567
                                                                    (lam lookup_self_162_32356
                                                                    (lam lookup_lst_163_32357
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    lookup_lst_163_32357]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_165_32359
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32577
                                                                    lookup_head_p_165_32359]
                                                                    vpp_policy_b_115_32324]
                                                                    (delay
                                                                    [Z_32567
                                                                    (lam lookup_self_147_32365
                                                                    (lam lookup_lst_148_32366
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    lookup_lst_148_32366]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_150_32368
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32577
                                                                    lookup_head_p_150_32368]
                                                                    vpp_name_b_116_32329]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_32578
                                                                    lookup_head_p_150_32368]])
                                                                    (delay
                                                                    [lookup_self_147_32365
                                                                    [f_tailList_32575
                                                                    lookup_lst_148_32366]])]))
                                                                    [f_headList_32574
                                                                    lookup_lst_148_32366]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_32578
                                                                    lookup_head_p_165_32359]]])
                                                                    (delay
                                                                    [lookup_self_162_32356
                                                                    [f_tailList_32575
                                                                    lookup_lst_163_32357]])]))
                                                                    [f_headList_32574
                                                                    lookup_lst_163_32357]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    vpp_oflds_118_32340]]]]]])
                                                                    (delay
                                                                    [vpp_self_110_32334
                                                                    [f_tailList_32575
                                                                    vpp_lst_111_32335]
                                                                    vpp_acc_112_32336])]))
                                                                    (delay
                                                                    [vpp_self_110_32334
                                                                    [f_tailList_32575
                                                                    vpp_lst_111_32335]
                                                                    vpp_acc_112_32336])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    vpp_oflds_118_32340]]]]]])
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    vpp_lst_111_32335]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    v3_txinfo_fields_32194]]]]
                                                                    (con integer 0)])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]]])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]])
                                                                    [f_headList_32574
                                                                    link_fields_cached_listing_datum_26_32288]]
                                                                    [(builtin subtractInteger)
                                                                    [(builtin subtractInteger)
                                                                    WS_PRICE_CACHE_uw_35_32291
                                                                    WS_ROYALTY_AMT_32310]
                                                                    WS_MARKET_AMT_32314]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin lessThanInteger)
                                                                    [(lam vpp_pkh_b_239_32401
                                                                    [(lam vpp_policy_b_240_32405
                                                                    [(lam vpp_name_b_241_32410
                                                                    [Z_32567
                                                                    (lam vpp_self_235_32415
                                                                    (lam vpp_lst_236_32416
                                                                    (lam vpp_acc_237_32417
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    vpp_lst_236_32416]
                                                                    (delay
                                                                    vpp_acc_237_32417)
                                                                    (delay
                                                                    [(lam vpp_oflds_243_32421
                                                                    [(lam vpp_cpair_247_32426
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32577
                                                                    vpp_cpair_247_32426]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    vpp_cpair_247_32426]]
                                                                    vpp_pkh_b_239_32401]
                                                                    (delay
                                                                    [vpp_self_235_32415
                                                                    [f_tailList_32575
                                                                    vpp_lst_236_32416]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_237_32417
                                                                    [Z_32567
                                                                    (lam lookup_self_287_32437
                                                                    (lam lookup_lst_288_32438
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    lookup_lst_288_32438]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_290_32440
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32577
                                                                    lookup_head_p_290_32440]
                                                                    vpp_policy_b_240_32405]
                                                                    (delay
                                                                    [Z_32567
                                                                    (lam lookup_self_272_32446
                                                                    (lam lookup_lst_273_32447
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    lookup_lst_273_32447]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_275_32449
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32577
                                                                    lookup_head_p_275_32449]
                                                                    vpp_name_b_241_32410]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_32578
                                                                    lookup_head_p_275_32449]])
                                                                    (delay
                                                                    [lookup_self_272_32446
                                                                    [f_tailList_32575
                                                                    lookup_lst_273_32447]])]))
                                                                    [f_headList_32574
                                                                    lookup_lst_273_32447]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_32578
                                                                    lookup_head_p_290_32440]]])
                                                                    (delay
                                                                    [lookup_self_287_32437
                                                                    [f_tailList_32575
                                                                    lookup_lst_288_32438]])]))
                                                                    [f_headList_32574
                                                                    lookup_lst_288_32438]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    vpp_oflds_243_32421]]]]]])
                                                                    (delay
                                                                    [vpp_self_235_32415
                                                                    [f_tailList_32575
                                                                    vpp_lst_236_32416]
                                                                    vpp_acc_237_32417])]))
                                                                    (delay
                                                                    [vpp_self_235_32415
                                                                    [f_tailList_32575
                                                                    vpp_lst_236_32416]
                                                                    vpp_acc_237_32417])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    vpp_oflds_243_32421]]]]]])
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    vpp_lst_236_32416]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    v3_txinfo_fields_32194]]]]
                                                                    (con integer 0)])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]]])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]]]]
                                                                    WS_ROYALTY_AMT_32310]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin lessThanInteger)
                                                                    [(lam vpp_pkh_b_370_32485
                                                                    [(lam vpp_policy_b_371_32489
                                                                    [(lam vpp_name_b_372_32494
                                                                    [Z_32567
                                                                    (lam vpp_self_366_32499
                                                                    (lam vpp_lst_367_32500
                                                                    (lam vpp_acc_368_32501
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    vpp_lst_367_32500]
                                                                    (delay
                                                                    vpp_acc_368_32501)
                                                                    (delay
                                                                    [(lam vpp_oflds_374_32505
                                                                    [(lam vpp_cpair_378_32510
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32577
                                                                    vpp_cpair_378_32510]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    vpp_cpair_378_32510]]
                                                                    vpp_pkh_b_370_32485]
                                                                    (delay
                                                                    [vpp_self_366_32499
                                                                    [f_tailList_32575
                                                                    vpp_lst_367_32500]
                                                                    [(builtin addInteger)
                                                                    vpp_acc_368_32501
                                                                    [Z_32567
                                                                    (lam lookup_self_418_32521
                                                                    (lam lookup_lst_419_32522
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    lookup_lst_419_32522]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_421_32524
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32577
                                                                    lookup_head_p_421_32524]
                                                                    vpp_policy_b_371_32489]
                                                                    (delay
                                                                    [Z_32567
                                                                    (lam lookup_self_403_32530
                                                                    (lam lookup_lst_404_32531
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    lookup_lst_404_32531]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_406_32533
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32577
                                                                    lookup_head_p_406_32533]
                                                                    vpp_name_b_372_32494]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_32578
                                                                    lookup_head_p_406_32533]])
                                                                    (delay
                                                                    [lookup_self_403_32530
                                                                    [f_tailList_32575
                                                                    lookup_lst_404_32531]])]))
                                                                    [f_headList_32574
                                                                    lookup_lst_404_32531]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_32578
                                                                    lookup_head_p_421_32524]]])
                                                                    (delay
                                                                    [lookup_self_418_32521
                                                                    [f_tailList_32575
                                                                    lookup_lst_419_32522]])]))
                                                                    [f_headList_32574
                                                                    lookup_lst_419_32522]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    vpp_oflds_374_32505]]]]]])
                                                                    (delay
                                                                    [vpp_self_366_32499
                                                                    [f_tailList_32575
                                                                    vpp_lst_367_32500]
                                                                    vpp_acc_368_32501])]))
                                                                    (delay
                                                                    [vpp_self_366_32499
                                                                    [f_tailList_32575
                                                                    vpp_lst_367_32500]
                                                                    vpp_acc_368_32501])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    vpp_oflds_374_32505]]]]]])
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32574
                                                                    vpp_lst_367_32500]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    v3_txinfo_fields_32194]]]]
                                                                    (con integer 0)])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]]])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]])
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]]]]]]]
                                                                    WS_MARKET_AMT_32314]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))]))
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_PRICE_CACHE_uw_35_32291
                                                                    WS_MKT_BPS_CACHE_uw_65_32306]
                                                                    (con integer 10000)]])
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_PRICE_CACHE_uw_35_32291
                                                                    WS_ROY_BPS_CACHE_uw_49_32298]
                                                                    (con integer 10000)]])
                                                                    [(builtin unIData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    link_fields_cached_listing_datum_26_32288]]]])
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM_32261]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    LISTING_REDEEMER_32178]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [Z_32567
                                                                    (lam contains_rec_32274
                                                                    (lam elem_32275
                                                                    (lam lst_32276
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [f_nullList_32576
                                                                    lst_32276]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32573
                                                                    [(builtin equalsData)
                                                                    elem_32275
                                                                    [f_headList_32574
                                                                    lst_32276]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_32274
                                                                    elem_32275
                                                                    [f_tailList_32575
                                                                    lst_32276]])]))]))))
                                                                    [f_headList_32574
                                                                    [f_sndPair_32578
                                                                    [(builtin unConstrData)
                                                                    LISTING_DATUM_32261]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_32574
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    [f_tailList_32575
                                                                    v3_txinfo_fields_32194]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_32574
                                                                    v3_md_fields_32258]])
                                                                    [f_tailList_32575
                                                                    v3_md_fields_32258]])]))
                                                                    [f_sndPair_32578
                                                                    v3_md_pair_32255]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_32245]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_32574
                                                                    v3_shape_tail_492_32241]])
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_492_32241]])]))
                                                                    [f_headList_32574
                                                                    v3_si_fields_32239]])
                                                                    [f_tailList_32575
                                                                    v3_si_fields_32239]])]))
                                                                    [f_sndPair_32578
                                                                    v3_si_pair_32236]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_32181]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_539_32222]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_537_32220]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_535_32218]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_533_32216]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_531_32214]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_529_32212]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_527_32210]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_525_32208]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_523_32206]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_521_32204]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_519_32202]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_517_32200]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_515_32198]])]))
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_513_32196]])]))
                                                                    [f_tailList_32575
                                                                    v3_txinfo_fields_32194]])]))
                                                                    [f_sndPair_32578
                                                                    v3_txinfo_pair_32191]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    LISTING_TRANSACTION_32175]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_32574
                                                                    v3_shape_tail_590_32177]])
                                                                    [f_tailList_32575
                                                                    v3_shape_tail_590_32177]])]))
                                                                [f_headList_32574
                                                                  v3_shape_tail_588_32174]])
                                                             [f_tailList_32575
                                                               v3_shape_tail_588_32174]])]))
                                                    [f_headList_32574
                                                      v3_ctx_fields_32172]])
                                                 [f_tailList_32575
                                                   v3_ctx_fields_32172]])]))
                                        [f_sndPair_32578 v3_ctx_pair_32169]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_32568
                      [(lam x_32569
                         [f_32568 (lam v_32570 [x_32569 x_32569 v_32570])])
                        (lam x_32571
                          [f_32568 (lam v_32572 [x_32571 x_32571 v_32572])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])