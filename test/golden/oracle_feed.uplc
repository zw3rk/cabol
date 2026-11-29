(program 1.1.0
[(lam f_headList_230
   [(lam f_tailList_231
      [(lam f_chooseData_232
         [(lam f_sndPair_233
            [(lam factor_234
               [(lam cse_0_229
                  (lam ctx_0
                    (case
                      [factor_234 ctx_0]
                      (error)
                      (case
                        [(builtin unConstrData) ctx_0]
                        (lam pv11_pair_a_207
                          (lam pv11_pair_b_208
                            (case
                              [(builtin equalsInteger)
                                pv11_pair_a_207
                                (con integer 0)]
                              (error)
                              (case
                                pv11_pair_b_208
                                (lam pv11_list_h_227
                                  (lam pv11_list_t_228
                                    (case
                                      pv11_list_t_228
                                      (lam pv11_list_h_225
                                        (lam pv11_list_t_226
                                          (case
                                            pv11_list_t_226
                                            (lam pv11_list_h_223
                                              (lam pv11_list_t_224
                                                (case
                                                  pv11_list_t_224
                                                  (lam pv11_list_h_221
                                                    (lam pv11_list_t_222
                                                      (error)))
                                                  (case
                                                    [factor_234
                                                      pv11_list_h_227]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_227]
                                                      (lam pv11_pair_a_205
                                                        (lam pv11_pair_b_206
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_205
                                                              (con integer 0)]
                                                            (error)
                                                            (case
                                                              [(force
                                                                 (builtin nullList))
                                                                [f_tailList_231
                                                                  [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_206]]]
                                                              (error)
                                                              (case
                                                                [factor_234
                                                                  pv11_list_h_223]
                                                                (error)
                                                                (case
                                                                  [(builtin unConstrData)
                                                                    pv11_list_h_223]
                                                                  (lam pv11_pair_a_203
                                                                    (lam pv11_pair_b_204
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_203
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_204
                                                                    (lam pv11_list_h_219
                                                                    (lam pv11_list_t_220
                                                                    (case
                                                                    pv11_list_t_220
                                                                    (lam pv11_list_h_217
                                                                    (lam pv11_list_t_218
                                                                    (case
                                                                    pv11_list_t_218
                                                                    (lam pv11_list_h_215
                                                                    (lam pv11_list_t_216
                                                                    (error)))
                                                                    (case
                                                                    [factor_234
                                                                    pv11_list_h_219]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_219]
                                                                    (lam pv11_pair_a_201
                                                                    (lam pv11_pair_b_202
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_201
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_181_60
                                                                    [(lam v3_pay_txid_167_61
                                                                    [(lam v3_shape_tail_182_62
                                                                    [(lam v3_pay_idx_168_63
                                                                    (case
                                                                    v3_shape_tail_182_62
                                                                    (lam pv11_list_h_213
                                                                    (lam pv11_list_t_214
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_232
                                                                    v3_pay_txid_167_61
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_232
                                                                    v3_pay_idx_168_63
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_234
                                                                    pv11_list_h_217]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_217]
                                                                    (lam pv11_pair_a_199
                                                                    (lam pv11_pair_b_200
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_199
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_200
                                                                    (lam pv11_list_h_211
                                                                    (lam pv11_list_t_212
                                                                    (case
                                                                    pv11_list_t_212
                                                                    (lam pv11_list_h_209
                                                                    (lam pv11_list_t_210
                                                                    (error)))
                                                                    [(lam link_fields_cached_feed_datum_1_81
                                                                    [(lam link_fields_cached_update_redeemer_6_84
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_230
                                                                    link_fields_cached_update_redeemer_6_84]]
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_230
                                                                    link_fields_cached_feed_datum_1_81]]
                                                                    (con integer 1)]]
                                                                    (error)
                                                                    [(lam WS_NEW_RID_uw_29_94
                                                                    [(lam WS_NEW_PRICE_uw_35_95
                                                                    [(lam WS_NEW_PUB_uw_43_96
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin verifyEd25519Signature)
                                                                    (con bytestring #4142434445464748494a4b4c4d4e4f505152535455565758595a303132333435)
                                                                    [(builtin sha2_256)
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    [cse_0_229
                                                                    WS_NEW_RID_uw_29_94]
                                                                    [cse_0_229
                                                                    WS_NEW_PRICE_uw_35_95]]
                                                                    [cse_0_229
                                                                    WS_NEW_PUB_uw_43_96]]]
                                                                    [(builtin unBData)
                                                                    [f_headList_230
                                                                    [f_tailList_231
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 2)
                                                                    link_fields_cached_update_redeemer_6_84]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam voa_cached_toflds_76_119
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    [f_headList_230
                                                                    [f_sndPair_233
                                                                    [(builtin unConstrData)
                                                                    [f_headList_230
                                                                    voa_cached_toflds_76_119]]]]]
                                                                    (lam pv11_pair_a_197
                                                                    (lam pv11_pair_b_198
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_197
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_230
                                                                    pv11_pair_b_198]
                                                                    [(builtin bData)
                                                                    (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_230
                                                                    [f_sndPair_233
                                                                    [(builtin unConstrData)
                                                                    [f_headList_230
                                                                    [f_tailList_231
                                                                    [f_tailList_231
                                                                    voa_cached_toflds_76_119]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_RID_uw_29_94]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PRICE_uw_35_95]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PUB_uw_43_96]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]
                                                                    (error)
                                                                    (con unit ()))))))))
                                                                    [f_sndPair_233
                                                                    [(builtin unConstrData)
                                                                    [f_headList_230
                                                                    [(builtin unListData)
                                                                    [f_headList_230
                                                                    [f_tailList_231
                                                                    [f_tailList_231
                                                                    pv11_pair_b_206]]]]]]]])]))
                                                                    [(builtin unIData)
                                                                    [f_headList_230
                                                                    [f_tailList_231
                                                                    [f_tailList_231
                                                                    link_fields_cached_update_redeemer_6_84]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_230
                                                                    [f_tailList_231
                                                                    link_fields_cached_update_redeemer_6_84]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_230
                                                                    link_fields_cached_update_redeemer_6_84]]]))
                                                                    [f_sndPair_233
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_225]]])
                                                                    [f_sndPair_233
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_211]]])))
                                                                    (error)))))))))))
                                                                    [f_headList_230
                                                                    v3_shape_tail_181_60]])
                                                                    [f_tailList_231
                                                                    v3_shape_tail_181_60]])
                                                                    [f_headList_230
                                                                    pv11_pair_b_202]])
                                                                    [f_tailList_231
                                                                    pv11_pair_b_202]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                            (error))))
                                      (error))))
                                (error)))))))))
                 [(builtin integerToByteString)
                   (con bool True)
                   (con integer 8)]])
              (lam ctx_235
                [f_chooseData_232
                  ctx_235
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (force (builtin sndPair)))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])