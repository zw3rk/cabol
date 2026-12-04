(program 1.1.0
[(lam f_headList_251
   [(lam f_tailList_252
      [(lam f_chooseData_253
         [(lam factor_256
            [(lam factor_254
               (lam ctx_0
                 (case
                   [factor_254 ctx_0]
                   (error)
                   (case
                     [(builtin unConstrData) ctx_0]
                     (lam pv11_pair_a_229
                       (lam pv11_pair_b_230
                         (case
                           [(builtin equalsInteger)
                             pv11_pair_a_229
                             (con integer 0)]
                           (error)
                           (case
                             pv11_pair_b_230
                             (lam pv11_list_h_249
                               (lam pv11_list_t_250
                                 (case
                                   pv11_list_t_250
                                   (lam pv11_list_h_247
                                     (lam pv11_list_t_248
                                       (case
                                         pv11_list_t_248
                                         (lam pv11_list_h_245
                                           (lam pv11_list_t_246
                                             (case
                                               pv11_list_t_246
                                               (lam pv11_list_h_243
                                                 (lam pv11_list_t_244 (error)))
                                               (case
                                                 [factor_254 pv11_list_h_249]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_249]
                                                   (lam pv11_pair_a_227
                                                     (lam pv11_pair_b_228
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_227
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_252
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_228]]]
                                                           (error)
                                                           (case
                                                             [factor_254
                                                               pv11_list_h_245]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_245]
                                                               (lam pv11_pair_a_225
                                                                 (lam pv11_pair_b_226
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_225
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_226
                                                                    (lam pv11_list_h_241
                                                                    (lam pv11_list_t_242
                                                                    (case
                                                                    pv11_list_t_242
                                                                    (lam pv11_list_h_239
                                                                    (lam pv11_list_t_240
                                                                    (case
                                                                    pv11_list_t_240
                                                                    (lam pv11_list_h_237
                                                                    (lam pv11_list_t_238
                                                                    (error)))
                                                                    (case
                                                                    [factor_254
                                                                    pv11_list_h_241]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_241]
                                                                    (lam pv11_pair_a_223
                                                                    (lam pv11_pair_b_224
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_223
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_183_59
                                                                    [(lam v3_pay_txid_169_60
                                                                    [(lam v3_shape_tail_184_61
                                                                    [(lam v3_pay_idx_170_62
                                                                    (case
                                                                    v3_shape_tail_184_61
                                                                    (lam pv11_list_h_235
                                                                    (lam pv11_list_t_236
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_253
                                                                    v3_pay_txid_169_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_253
                                                                    v3_pay_idx_170_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_254
                                                                    pv11_list_h_239]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_239]
                                                                    (lam pv11_pair_a_221
                                                                    (lam pv11_pair_b_222
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_221
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_222
                                                                    (lam pv11_list_h_233
                                                                    (lam pv11_list_t_234
                                                                    (case
                                                                    pv11_list_t_234
                                                                    (lam pv11_list_h_231
                                                                    (lam pv11_list_t_232
                                                                    (error)))
                                                                    [(lam link_fields_cached_amm_datum_1_80
                                                                    [(lam WS_X_uw_8_81
                                                                    [(lam WS_Y_uw_14_82
                                                                    [(lam link_fields_cached_amm_redeemer_16_85
                                                                    [(lam WS_DX_uw_25_86
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_DX_uw_25_86]
                                                                    (error)
                                                                    [(lam WS_DX_FEE_89
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_251
                                                                    link_fields_cached_amm_redeemer_16_85]]
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_251
                                                                    link_fields_cached_amm_redeemer_16_85]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    [(lam WS_DY_143
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_143
                                                                    [(builtin unIData)
                                                                    [f_headList_251
                                                                    [f_tailList_252
                                                                    [f_tailList_252
                                                                    link_fields_cached_amm_redeemer_16_85]]]]]
                                                                    [(lam WS_Y_NEW_145
                                                                    [(lam WS_X_NEW_147
                                                                    [factor_256
                                                                    WS_X_NEW_147
                                                                    WS_Y_NEW_145
                                                                    WS_X_uw_8_81
                                                                    WS_Y_uw_14_82
                                                                    link_fields_cached_amm_redeemer_16_85])
                                                                    [(builtin subtractInteger)
                                                                    WS_X_uw_8_81
                                                                    WS_DY_143]])
                                                                    [(builtin addInteger)
                                                                    WS_Y_uw_14_82
                                                                    WS_DX_uw_25_86]]
                                                                    (error)))
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_81
                                                                    WS_DX_FEE_89]
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_82
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_89]]])
                                                                    [(lam WS_DY_101
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_101
                                                                    [(builtin unIData)
                                                                    [f_headList_251
                                                                    [f_tailList_252
                                                                    [f_tailList_252
                                                                    link_fields_cached_amm_redeemer_16_85]]]]]
                                                                    [(lam WS_X_NEW_103
                                                                    [(lam WS_Y_NEW_105
                                                                    [factor_256
                                                                    WS_X_NEW_103
                                                                    WS_Y_NEW_105
                                                                    WS_X_uw_8_81
                                                                    WS_Y_uw_14_82
                                                                    link_fields_cached_amm_redeemer_16_85])
                                                                    [(builtin subtractInteger)
                                                                    WS_Y_uw_14_82
                                                                    WS_DY_101]])
                                                                    [(builtin addInteger)
                                                                    WS_X_uw_8_81
                                                                    WS_DX_uw_25_86]]
                                                                    (error)))
                                                                    [(builtin quotientInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_82
                                                                    WS_DX_FEE_89]
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_81
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_89]]]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_DX_uw_25_86
                                                                    (con integer 997)]]))
                                                                    [(builtin unIData)
                                                                    [f_headList_251
                                                                    [f_tailList_252
                                                                    link_fields_cached_amm_redeemer_16_85]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_247]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_251
                                                                    [f_tailList_252
                                                                    link_fields_cached_amm_datum_1_80]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_251
                                                                    link_fields_cached_amm_datum_1_80]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_233]]])))
                                                                    (error)))))))))))
                                                                    [f_headList_251
                                                                    v3_shape_tail_183_59]])
                                                                    [f_tailList_252
                                                                    v3_shape_tail_183_59]])
                                                                    [f_headList_251
                                                                    pv11_pair_b_224]])
                                                                    [f_tailList_252
                                                                    pv11_pair_b_224]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error))))
                                   (error))))
                             (error)))))))))
              (lam ctx_255
                [f_chooseData_253
                  ctx_255
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (lam WS_X_NEW_257
             (lam WS_Y_NEW_258
               (lam WS_X_uw_8_259
                 (lam WS_Y_uw_14_260
                   (lam link_fields_cached_amm_redeemer_16_261
                     (case
                       [(builtin lessThanInteger)
                         [(builtin multiplyInteger) WS_X_NEW_257 WS_Y_NEW_258]
                         [(builtin multiplyInteger)
                           WS_X_uw_8_259
                           WS_Y_uw_14_260]]
                       (case
                         [(builtin equalsInteger)
                           [(builtin unIData)
                             [f_headList_251
                               [f_tailList_252
                                 [(force (builtin dropList))
                                   (con integer 2)
                                   link_fields_cached_amm_redeemer_16_261]]]]
                           WS_X_NEW_257]
                         (error)
                         (case
                           [(builtin equalsInteger)
                             [(builtin unIData)
                               [f_headList_251
                                 [f_tailList_252
                                   [(force (builtin dropList))
                                     (con integer 3)
                                     link_fields_cached_amm_redeemer_16_261]]]]
                             WS_Y_NEW_258]
                           (error)
                           (con unit ())))
                       (error)))))))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])