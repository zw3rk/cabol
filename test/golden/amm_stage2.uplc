(program 1.1.0
[(lam f_ifThenElse_30394
   [(lam f_headList_30395
      [(lam f_tailList_30396
         [(lam f_nullList_30397
            [(lam f_fstPair_30398
               [(lam f_sndPair_30399
                  [(lam Z_30388
                     (lam ctx_0
                       (force
                         [f_ifThenElse_30394
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_30008 (con integer 0))
                               (lam choose_data_case_30007 (con integer 1))
                               (lam choose_data_case_30006 (con integer 2))
                               (lam choose_data_case_30005 (con integer 3))
                               (lam choose_data_case_30004 (con integer 4))
                               (lam choose_data_case_30003 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_30011
                                (force
                                  [f_ifThenElse_30394
                                    [(builtin equalsInteger)
                                      [f_fstPair_30398 v3_ctx_pair_30011]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_30014
                                         (force
                                           [f_ifThenElse_30394
                                             [f_nullList_30397
                                               v3_ctx_fields_30014]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_401_30016
                                                  [(lam AMM_TRANSACTION_30017
                                                     (force
                                                       [f_ifThenElse_30394
                                                         [f_nullList_30397
                                                           v3_shape_tail_401_30016]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_403_30019
                                                              [(lam AMM_REDEEMER_30020
                                                                 (force
                                                                   [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_403_30019]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_405_30022
                                                                    [(lam SCRIPT_INFO_30023
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_405_30022]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    AMM_TRANSACTION_30017
                                                                    (lam choose_data_case_30030
                                                                    (con integer 0))
                                                                    (lam choose_data_case_30029
                                                                    (con integer 1))
                                                                    (lam choose_data_case_30028
                                                                    (con integer 2))
                                                                    (lam choose_data_case_30027
                                                                    (con integer 3))
                                                                    (lam choose_data_case_30026
                                                                    (con integer 4))
                                                                    (lam choose_data_case_30025
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_30033
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_30398
                                                                    v3_txinfo_pair_30033]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_30036
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_txinfo_fields_30036]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_326_30038
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_326_30038]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_328_30040
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_328_30040]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_330_30042
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_330_30042]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_332_30044
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_332_30044]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_334_30046
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_334_30046]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_336_30048
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_336_30048]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_338_30050
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_338_30050]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_340_30052
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_340_30052]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_342_30054
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_342_30054]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_344_30056
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_344_30056]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_346_30058
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_346_30058]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_348_30060
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_348_30060]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_350_30062
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_350_30062]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_352_30064
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_352_30064]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_354_30066
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_354_30066]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_354_30066]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_30023
                                                                    (lam choose_data_case_30075
                                                                    (con integer 0))
                                                                    (lam choose_data_case_30074
                                                                    (con integer 1))
                                                                    (lam choose_data_case_30073
                                                                    (con integer 2))
                                                                    (lam choose_data_case_30072
                                                                    (con integer 3))
                                                                    (lam choose_data_case_30071
                                                                    (con integer 4))
                                                                    (lam choose_data_case_30070
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_30078
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_30398
                                                                    v3_si_pair_30078]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_30081
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_si_fields_30081]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_305_30083
                                                                    [(lam CURRENT_SPENDING_UTXO_30084
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_305_30083]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_307_30086
                                                                    [(lam v3_maybeDatum_30087
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_307_30086]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_30087
                                                                    (lam choose_data_case_30094
                                                                    (con integer 0))
                                                                    (lam choose_data_case_30093
                                                                    (con integer 1))
                                                                    (lam choose_data_case_30092
                                                                    (con integer 2))
                                                                    (lam choose_data_case_30091
                                                                    (con integer 3))
                                                                    (lam choose_data_case_30090
                                                                    (con integer 4))
                                                                    (lam choose_data_case_30089
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_30097
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_30398
                                                                    v3_md_pair_30097]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_30100
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_md_fields_30100]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_289_30102
                                                                    [(lam AMM_DATUM_30103
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    v3_shape_tail_289_30102]
                                                                    (delay
                                                                    [(lam link_fields_cached_amm_datum_1_30107
                                                                    [(lam WS_X_uw_8_30109
                                                                    [(lam WS_Y_uw_14_30112
                                                                    [(lam link_fields_cached_amm_redeemer_16_30115
                                                                    [(lam WS_DX_uw_25_30118
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_DX_uw_25_30118]
                                                                    (delay
                                                                    [(lam WS_DX_FEE_30120
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_30395
                                                                    link_fields_cached_amm_redeemer_16_30115]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam WS_DY_30261
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_30261
                                                                    [(builtin unIData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [f_tailList_30396
                                                                    link_fields_cached_amm_redeemer_16_30115]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_X_NEW_30263
                                                                    [(lam WS_Y_NEW_30265
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW_30263
                                                                    WS_Y_NEW_30265]
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_30109
                                                                    WS_Y_uw_14_30112]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam voa_cached_toflds_121_30278
                                                                    [(lam ash_pc_pair_148_30283
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_30398
                                                                    ash_pc_pair_148_30283]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_headList_30395
                                                                    [f_sndPair_30399
                                                                    ash_pc_pair_148_30283]]
                                                                    [(builtin bData)
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]]
                                                                    (delay
                                                                    [(lam voa_cached_outer_165_30292
                                                                    [(lam WS_CHK_A_30325
                                                                    [(lam WS_CHK_B_30358
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_A_30325
                                                                    WS_X_NEW_30263]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_B_30358
                                                                    WS_Y_NEW_30265]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_headList_30395
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [f_tailList_30396
                                                                    voa_cached_toflds_121_30278]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_X_NEW_30263]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_Y_NEW_30265]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [Z_30388
                                                                    (lam lookup_self_238_30326
                                                                    (lam lookup_lst_239_30327
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_239_30327]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_241_30329
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_241_30329]
                                                                    [(builtin bData)
                                                                    (con bytestring #4242)]]
                                                                    (delay
                                                                    [Z_30388
                                                                    (lam lookup_self_223_30336
                                                                    (lam lookup_lst_224_30337
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_224_30337]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_226_30339
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_226_30339]
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_226_30339]])
                                                                    (delay
                                                                    [lookup_self_223_30336
                                                                    [f_tailList_30396
                                                                    lookup_lst_224_30337]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_224_30337]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_241_30329]]])
                                                                    (delay
                                                                    [lookup_self_238_30326
                                                                    [f_tailList_30396
                                                                    lookup_lst_239_30327]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_239_30327]])])))
                                                                    voa_cached_outer_165_30292]])
                                                                    [Z_30388
                                                                    (lam lookup_self_199_30293
                                                                    (lam lookup_lst_200_30294
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_200_30294]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_202_30296
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_202_30296]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    (delay
                                                                    [Z_30388
                                                                    (lam lookup_self_184_30303
                                                                    (lam lookup_lst_185_30304
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_185_30304]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_187_30306
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_187_30306]
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_187_30306]])
                                                                    (delay
                                                                    [lookup_self_184_30303
                                                                    [f_tailList_30396
                                                                    lookup_lst_185_30304]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_185_30304]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_202_30296]]])
                                                                    (delay
                                                                    [lookup_self_199_30293
                                                                    [f_tailList_30396
                                                                    lookup_lst_200_30294]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_200_30294]])])))
                                                                    voa_cached_outer_165_30292]])
                                                                    [(builtin unMapData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    voa_cached_toflds_121_30278]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    voa_cached_toflds_121_30278]]]]]])
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [(builtin unListData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [f_tailList_30396
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    AMM_TRANSACTION_30017]]]]]]]]]]])]))
                                                                    [(builtin subtractInteger)
                                                                    WS_Y_uw_14_30112
                                                                    WS_DY_30261]])
                                                                    [(builtin addInteger)
                                                                    WS_X_uw_8_30109
                                                                    WS_DX_uw_25_30118]])]))
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_30112
                                                                    WS_DX_FEE_30120]
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_30109
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_30120]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_30395
                                                                    link_fields_cached_amm_redeemer_16_30115]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam WS_DY_30128
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_30128
                                                                    [(builtin unIData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [f_tailList_30396
                                                                    link_fields_cached_amm_redeemer_16_30115]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_Y_NEW_30130
                                                                    [(lam WS_X_NEW_30132
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW_30132
                                                                    WS_Y_NEW_30130]
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_30109
                                                                    WS_Y_uw_14_30112]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam voa_cached_toflds_121_30145
                                                                    [(lam ash_pc_pair_148_30150
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_30398
                                                                    ash_pc_pair_148_30150]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_headList_30395
                                                                    [f_sndPair_30399
                                                                    ash_pc_pair_148_30150]]
                                                                    [(builtin bData)
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]]
                                                                    (delay
                                                                    [(lam voa_cached_outer_165_30159
                                                                    [(lam WS_CHK_A_30192
                                                                    [(lam WS_CHK_B_30225
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_A_30192
                                                                    WS_X_NEW_30132]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsInteger)
                                                                    WS_CHK_B_30225
                                                                    WS_Y_NEW_30130]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_headList_30395
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [f_tailList_30396
                                                                    voa_cached_toflds_121_30145]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_X_NEW_30132]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_Y_NEW_30130]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [Z_30388
                                                                    (lam lookup_self_238_30193
                                                                    (lam lookup_lst_239_30194
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_239_30194]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_241_30196
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_241_30196]
                                                                    [(builtin bData)
                                                                    (con bytestring #4242)]]
                                                                    (delay
                                                                    [Z_30388
                                                                    (lam lookup_self_223_30203
                                                                    (lam lookup_lst_224_30204
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_224_30204]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_226_30206
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_226_30206]
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_226_30206]])
                                                                    (delay
                                                                    [lookup_self_223_30203
                                                                    [f_tailList_30396
                                                                    lookup_lst_224_30204]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_224_30204]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_241_30196]]])
                                                                    (delay
                                                                    [lookup_self_238_30193
                                                                    [f_tailList_30396
                                                                    lookup_lst_239_30194]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_239_30194]])])))
                                                                    voa_cached_outer_165_30159]])
                                                                    [Z_30388
                                                                    (lam lookup_self_199_30160
                                                                    (lam lookup_lst_200_30161
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_200_30161]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_202_30163
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_202_30163]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    (delay
                                                                    [Z_30388
                                                                    (lam lookup_self_184_30170
                                                                    (lam lookup_lst_185_30171
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [f_nullList_30397
                                                                    lookup_lst_185_30171]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_187_30173
                                                                    (force
                                                                    [f_ifThenElse_30394
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_30398
                                                                    lookup_head_p_187_30173]
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_187_30173]])
                                                                    (delay
                                                                    [lookup_self_184_30170
                                                                    [f_tailList_30396
                                                                    lookup_lst_185_30171]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_185_30171]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_30399
                                                                    lookup_head_p_202_30163]]])
                                                                    (delay
                                                                    [lookup_self_199_30160
                                                                    [f_tailList_30396
                                                                    lookup_lst_200_30161]])]))
                                                                    [f_headList_30395
                                                                    lookup_lst_200_30161]])])))
                                                                    voa_cached_outer_165_30159]])
                                                                    [(builtin unMapData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    voa_cached_toflds_121_30145]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    voa_cached_toflds_121_30145]]]]]])
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [(builtin unListData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    [f_tailList_30396
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    AMM_TRANSACTION_30017]]]]]]]]]]])]))
                                                                    [(builtin subtractInteger)
                                                                    WS_X_uw_8_30109
                                                                    WS_DY_30128]])
                                                                    [(builtin addInteger)
                                                                    WS_Y_uw_14_30112
                                                                    WS_DX_uw_25_30118]])]))
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_30109
                                                                    WS_DX_FEE_30120]
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_30112
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_30120]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_DX_uw_25_30118
                                                                    (con integer 997)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unIData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    link_fields_cached_amm_redeemer_16_30115]]]])
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    AMM_REDEEMER_30020]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_30395
                                                                    [f_tailList_30396
                                                                    link_fields_cached_amm_datum_1_30107]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_30395
                                                                    link_fields_cached_amm_datum_1_30107]]])
                                                                    [f_sndPair_30399
                                                                    [(builtin unConstrData)
                                                                    AMM_DATUM_30103]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_30395
                                                                    v3_md_fields_30100]])
                                                                    [f_tailList_30396
                                                                    v3_md_fields_30100]])]))
                                                                    [f_sndPair_30399
                                                                    v3_md_pair_30097]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_30087]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_30395
                                                                    v3_shape_tail_305_30083]])
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_305_30083]])]))
                                                                    [f_headList_30395
                                                                    v3_si_fields_30081]])
                                                                    [f_tailList_30396
                                                                    v3_si_fields_30081]])]))
                                                                    [f_sndPair_30399
                                                                    v3_si_pair_30078]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_30023]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_352_30064]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_350_30062]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_348_30060]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_346_30058]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_344_30056]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_342_30054]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_340_30052]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_338_30050]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_336_30048]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_334_30046]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_332_30044]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_330_30042]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_328_30040]])]))
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_326_30038]])]))
                                                                    [f_tailList_30396
                                                                    v3_txinfo_fields_30036]])]))
                                                                    [f_sndPair_30399
                                                                    v3_txinfo_pair_30033]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    AMM_TRANSACTION_30017]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_30395
                                                                    v3_shape_tail_403_30019]])
                                                                    [f_tailList_30396
                                                                    v3_shape_tail_403_30019]])]))
                                                                [f_headList_30395
                                                                  v3_shape_tail_401_30016]])
                                                             [f_tailList_30396
                                                               v3_shape_tail_401_30016]])]))
                                                    [f_headList_30395
                                                      v3_ctx_fields_30014]])
                                                 [f_tailList_30396
                                                   v3_ctx_fields_30014]])]))
                                        [f_sndPair_30399 v3_ctx_pair_30011]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_30389
                      [(lam x_30390
                         [f_30389 (lam v_30391 [x_30390 x_30390 v_30391])])
                        (lam x_30392
                          [f_30389 (lam v_30393 [x_30392 x_30392 v_30393])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])