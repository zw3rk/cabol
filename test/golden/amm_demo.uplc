(program 1.1.0
[(lam f_ifThenElse_12397
   [(lam f_headList_12398
      [(lam f_tailList_12399
         [(lam f_nullList_12400
            [(lam f_fstPair_12401
               [(lam f_sndPair_12402
                  (lam ctx_0
                    (force
                      [f_ifThenElse_12397
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_12199 (con integer 0))
                            (lam choose_data_case_12198 (con integer 1))
                            (lam choose_data_case_12197 (con integer 2))
                            (lam choose_data_case_12196 (con integer 3))
                            (lam choose_data_case_12195 (con integer 4))
                            (lam choose_data_case_12194 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_12202
                             (force
                               [f_ifThenElse_12397
                                 [(builtin equalsInteger)
                                   [f_fstPair_12401 v3_ctx_pair_12202]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_12205
                                      (force
                                        [f_ifThenElse_12397
                                          [f_nullList_12400
                                            v3_ctx_fields_12205]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_264_12207
                                               [(lam AMM_TRANSACTION_12208
                                                  (force
                                                    [f_ifThenElse_12397
                                                      [f_nullList_12400
                                                        v3_shape_tail_264_12207]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_266_12210
                                                           [(lam AMM_REDEEMER_12211
                                                              (force
                                                                [f_ifThenElse_12397
                                                                  [f_nullList_12400
                                                                    v3_shape_tail_266_12210]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_268_12213
                                                                    [(lam SCRIPT_INFO_12214
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_268_12213]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    AMM_TRANSACTION_12208
                                                                    (lam choose_data_case_12221
                                                                    (con integer 0))
                                                                    (lam choose_data_case_12220
                                                                    (con integer 1))
                                                                    (lam choose_data_case_12219
                                                                    (con integer 2))
                                                                    (lam choose_data_case_12218
                                                                    (con integer 3))
                                                                    (lam choose_data_case_12217
                                                                    (con integer 4))
                                                                    (lam choose_data_case_12216
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_12224
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_12401
                                                                    v3_txinfo_pair_12224]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_12227
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_txinfo_fields_12227]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_189_12229
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_189_12229]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_191_12231
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_191_12231]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_193_12233
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_193_12233]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_195_12235
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_195_12235]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_197_12237
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_197_12237]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_199_12239
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_199_12239]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_201_12241
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_201_12241]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_203_12243
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_203_12243]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_205_12245
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_205_12245]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_207_12247
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_207_12247]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_209_12249
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_209_12249]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_211_12251
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_211_12251]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_213_12253
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_213_12253]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_215_12255
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_215_12255]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_217_12257
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_217_12257]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_217_12257]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_12214
                                                                    (lam choose_data_case_12266
                                                                    (con integer 0))
                                                                    (lam choose_data_case_12265
                                                                    (con integer 1))
                                                                    (lam choose_data_case_12264
                                                                    (con integer 2))
                                                                    (lam choose_data_case_12263
                                                                    (con integer 3))
                                                                    (lam choose_data_case_12262
                                                                    (con integer 4))
                                                                    (lam choose_data_case_12261
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_12269
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_12401
                                                                    v3_si_pair_12269]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_12272
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_si_fields_12272]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_168_12274
                                                                    [(lam CURRENT_SPENDING_UTXO_12275
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_168_12274]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_170_12277
                                                                    [(lam v3_maybeDatum_12278
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_170_12277]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_12278
                                                                    (lam choose_data_case_12285
                                                                    (con integer 0))
                                                                    (lam choose_data_case_12284
                                                                    (con integer 1))
                                                                    (lam choose_data_case_12283
                                                                    (con integer 2))
                                                                    (lam choose_data_case_12282
                                                                    (con integer 3))
                                                                    (lam choose_data_case_12281
                                                                    (con integer 4))
                                                                    (lam choose_data_case_12280
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_12288
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_12401
                                                                    v3_md_pair_12288]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_12291
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_md_fields_12291]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_152_12293
                                                                    [(lam AMM_DATUM_12294
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [f_nullList_12400
                                                                    v3_shape_tail_152_12293]
                                                                    (delay
                                                                    [(lam link_fields_cached_amm_datum_1_12298
                                                                    [(lam WS_X_uw_8_12300
                                                                    [(lam WS_Y_uw_14_12303
                                                                    [(lam link_fields_cached_amm_redeemer_16_12306
                                                                    [(lam WS_DX_uw_25_12309
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_DX_uw_25_12309]
                                                                    (delay
                                                                    [(lam WS_DX_FEE_12311
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    link_fields_cached_amm_redeemer_16_12306]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam WS_DY_12361
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_12361
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_redeemer_16_12306]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_X_NEW_12363
                                                                    [(lam WS_Y_NEW_12365
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW_12363
                                                                    WS_Y_NEW_12365]
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_12300
                                                                    WS_Y_uw_14_12303]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_redeemer_16_12306]]]]]
                                                                    WS_X_NEW_12363]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_redeemer_16_12306]]]]]]
                                                                    WS_Y_NEW_12365]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(builtin subtractInteger)
                                                                    WS_Y_uw_14_12303
                                                                    WS_DY_12361]])
                                                                    [(builtin addInteger)
                                                                    WS_X_uw_8_12300
                                                                    WS_DX_uw_25_12309]])]))
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_12303
                                                                    WS_DX_FEE_12311]
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_12300
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_12311]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    link_fields_cached_amm_redeemer_16_12306]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam WS_DY_12319
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_12319
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_redeemer_16_12306]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_Y_NEW_12321
                                                                    [(lam WS_X_NEW_12323
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW_12323
                                                                    WS_Y_NEW_12321]
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_12300
                                                                    WS_Y_uw_14_12303]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_redeemer_16_12306]]]]]
                                                                    WS_X_NEW_12323]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_12397
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_redeemer_16_12306]]]]]]
                                                                    WS_Y_NEW_12321]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(builtin subtractInteger)
                                                                    WS_X_uw_8_12300
                                                                    WS_DY_12319]])
                                                                    [(builtin addInteger)
                                                                    WS_Y_uw_14_12303
                                                                    WS_DX_uw_25_12309]])]))
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_12300
                                                                    WS_DX_FEE_12311]
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_12303
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_12311]]])
                                                                    (delay
                                                                    (error))]))]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_DX_uw_25_12309
                                                                    (con integer 997)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_redeemer_16_12306]]]])
                                                                    [f_sndPair_12402
                                                                    [(builtin unConstrData)
                                                                    AMM_REDEEMER_12211]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    [f_tailList_12399
                                                                    link_fields_cached_amm_datum_1_12298]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_12398
                                                                    link_fields_cached_amm_datum_1_12298]]])
                                                                    [f_sndPair_12402
                                                                    [(builtin unConstrData)
                                                                    AMM_DATUM_12294]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_12398
                                                                    v3_md_fields_12291]])
                                                                    [f_tailList_12399
                                                                    v3_md_fields_12291]])]))
                                                                    [f_sndPair_12402
                                                                    v3_md_pair_12288]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_12278]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_12398
                                                                    v3_shape_tail_168_12274]])
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_168_12274]])]))
                                                                    [f_headList_12398
                                                                    v3_si_fields_12272]])
                                                                    [f_tailList_12399
                                                                    v3_si_fields_12272]])]))
                                                                    [f_sndPair_12402
                                                                    v3_si_pair_12269]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_12214]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_215_12255]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_213_12253]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_211_12251]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_209_12249]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_207_12247]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_205_12245]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_203_12243]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_201_12241]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_199_12239]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_197_12237]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_195_12235]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_193_12233]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_191_12231]])]))
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_189_12229]])]))
                                                                    [f_tailList_12399
                                                                    v3_txinfo_fields_12227]])]))
                                                                    [f_sndPair_12402
                                                                    v3_txinfo_pair_12224]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    AMM_TRANSACTION_12208]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_12398
                                                                    v3_shape_tail_266_12210]])
                                                                    [f_tailList_12399
                                                                    v3_shape_tail_266_12210]])]))
                                                             [f_headList_12398
                                                               v3_shape_tail_264_12207]])
                                                          [f_tailList_12399
                                                            v3_shape_tail_264_12207]])]))
                                                 [f_headList_12398
                                                   v3_ctx_fields_12205]])
                                              [f_tailList_12399
                                                v3_ctx_fields_12205]])]))
                                     [f_sndPair_12402 v3_ctx_pair_12202]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])