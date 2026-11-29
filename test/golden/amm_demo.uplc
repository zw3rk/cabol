(program 1.1.0
[(lam f_headList_287
   [(lam f_tailList_288
      [(lam f_chooseData_289
         [(lam factor_300
            [(lam factor_298
               [(lam factor_290
                  (lam ctx_0
                    (case
                      [factor_298 ctx_0]
                      (error)
                      (case
                        [(builtin unConstrData) ctx_0]
                        (lam pv11_pair_a_265
                          (lam pv11_pair_b_266
                            (case
                              [(builtin equalsInteger)
                                pv11_pair_a_265
                                (con integer 0)]
                              (error)
                              (case
                                pv11_pair_b_266
                                (lam pv11_list_h_285
                                  (lam pv11_list_t_286
                                    (case
                                      pv11_list_t_286
                                      (lam pv11_list_h_283
                                        (lam pv11_list_t_284
                                          (case
                                            pv11_list_t_284
                                            (lam pv11_list_h_281
                                              (lam pv11_list_t_282
                                                (case
                                                  pv11_list_t_282
                                                  (lam pv11_list_h_279
                                                    (lam pv11_list_t_280
                                                      (error)))
                                                  (case
                                                    [factor_298
                                                      pv11_list_h_285]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_285]
                                                      (lam pv11_pair_a_263
                                                        (lam pv11_pair_b_264
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_263
                                                              (con integer 0)]
                                                            (error)
                                                            (case
                                                              [(force
                                                                 (builtin nullList))
                                                                [f_tailList_288
                                                                  [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_264]]]
                                                              (error)
                                                              (case
                                                                [factor_298
                                                                  pv11_list_h_281]
                                                                (error)
                                                                (case
                                                                  [(builtin unConstrData)
                                                                    pv11_list_h_281]
                                                                  (lam pv11_pair_a_261
                                                                    (lam pv11_pair_b_262
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_261
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_262
                                                                    (lam pv11_list_h_277
                                                                    (lam pv11_list_t_278
                                                                    (case
                                                                    pv11_list_t_278
                                                                    (lam pv11_list_h_275
                                                                    (lam pv11_list_t_276
                                                                    (case
                                                                    pv11_list_t_276
                                                                    (lam pv11_list_h_273
                                                                    (lam pv11_list_t_274
                                                                    (error)))
                                                                    (case
                                                                    [factor_298
                                                                    pv11_list_h_277]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_277]
                                                                    (lam pv11_pair_a_259
                                                                    (lam pv11_pair_b_260
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_259
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_257_59
                                                                    [(lam v3_pay_txid_243_60
                                                                    [(lam v3_shape_tail_258_61
                                                                    [(lam v3_pay_idx_244_62
                                                                    (case
                                                                    v3_shape_tail_258_61
                                                                    (lam pv11_list_h_271
                                                                    (lam pv11_list_t_272
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_289
                                                                    v3_pay_txid_243_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_289
                                                                    v3_pay_idx_244_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_298
                                                                    pv11_list_h_275]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_275]
                                                                    (lam pv11_pair_a_257
                                                                    (lam pv11_pair_b_258
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_257
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_258
                                                                    (lam pv11_list_h_269
                                                                    (lam pv11_list_t_270
                                                                    (case
                                                                    pv11_list_t_270
                                                                    (lam pv11_list_h_267
                                                                    (lam pv11_list_t_268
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
                                                                    [f_headList_287
                                                                    link_fields_cached_amm_redeemer_16_85]]
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    link_fields_cached_amm_redeemer_16_85]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    [(lam WS_NUM_155
                                                                    [(lam WS_DEN_159
                                                                    [(lam exneg_131_160
                                                                    [(lam exn2n_132_163
                                                                    [(lam k_lane86join_k_172_199
                                                                    [factor_290
                                                                    exn2n_132_163
                                                                    k_lane86join_k_172_199
                                                                    WS_DX_uw_25_86
                                                                    WS_X_uw_8_81
                                                                    WS_Y_uw_14_82
                                                                    exneg_131_160
                                                                    WS_NUM_155])
                                                                    (lam WS_DX_165
                                                                    (lam WS_DY_166
                                                                    (lam WS_X_167
                                                                    (lam WS_Y_168
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_166
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    [f_tailList_288
                                                                    link_fields_cached_amm_redeemer_16_85]]]]]
                                                                    [(lam WS_Y_NEW_170
                                                                    [(lam WS_X_NEW_172
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW_172
                                                                    WS_Y_NEW_170]
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_167
                                                                    WS_Y_168]]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 2)
                                                                    link_fields_cached_amm_redeemer_16_85]]]]
                                                                    WS_X_NEW_172]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 3)
                                                                    link_fields_cached_amm_redeemer_16_85]]]]
                                                                    WS_Y_NEW_170]
                                                                    (error)
                                                                    (con unit ())))
                                                                    (error)))
                                                                    [(builtin subtractInteger)
                                                                    WS_X_167
                                                                    WS_DY_166]])
                                                                    [(builtin addInteger)
                                                                    WS_Y_168
                                                                    WS_DX_165]]
                                                                    (error))))))])
                                                                    [factor_300
                                                                    exneg_131_160
                                                                    WS_DEN_159]])
                                                                    [(builtin lessThanInteger)
                                                                    WS_DEN_159
                                                                    (con integer 0)]])
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_82
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_89]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_81
                                                                    WS_DX_FEE_89]])
                                                                    [(lam WS_NUM_95
                                                                    [(lam WS_DEN_99
                                                                    [(lam exneg_62_100
                                                                    [(lam exn2n_63_103
                                                                    [(lam k_lane86join_k_103_139
                                                                    [factor_290
                                                                    exn2n_63_103
                                                                    k_lane86join_k_103_139
                                                                    WS_DX_uw_25_86
                                                                    WS_X_uw_8_81
                                                                    WS_Y_uw_14_82
                                                                    exneg_62_100
                                                                    WS_NUM_95])
                                                                    (lam WS_DX_105
                                                                    (lam WS_DY_106
                                                                    (lam WS_X_107
                                                                    (lam WS_Y_108
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    WS_DY_106
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    [f_tailList_288
                                                                    link_fields_cached_amm_redeemer_16_85]]]]]
                                                                    [(lam WS_X_NEW_110
                                                                    [(lam WS_Y_NEW_112
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_NEW_110
                                                                    WS_Y_NEW_112]
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_107
                                                                    WS_Y_108]]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 2)
                                                                    link_fields_cached_amm_redeemer_16_85]]]]
                                                                    WS_X_NEW_110]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 3)
                                                                    link_fields_cached_amm_redeemer_16_85]]]]
                                                                    WS_Y_NEW_112]
                                                                    (error)
                                                                    (con unit ())))
                                                                    (error)))
                                                                    [(builtin subtractInteger)
                                                                    WS_Y_108
                                                                    WS_DY_106]])
                                                                    [(builtin addInteger)
                                                                    WS_X_107
                                                                    WS_DX_105]]
                                                                    (error))))))])
                                                                    [factor_300
                                                                    exneg_62_100
                                                                    WS_DEN_99]])
                                                                    [(builtin lessThanInteger)
                                                                    WS_DEN_99
                                                                    (con integer 0)]])
                                                                    [(builtin addInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_X_uw_8_81
                                                                    (con integer 1000)]
                                                                    WS_DX_FEE_89]])
                                                                    [(builtin multiplyInteger)
                                                                    WS_Y_uw_14_82
                                                                    WS_DX_FEE_89]]))
                                                                    [(builtin multiplyInteger)
                                                                    WS_DX_uw_25_86
                                                                    (con integer 997)]]))
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    link_fields_cached_amm_redeemer_16_85]]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_283]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    [f_tailList_288
                                                                    link_fields_cached_amm_datum_1_80]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_287
                                                                    link_fields_cached_amm_datum_1_80]]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_269]]])))
                                                                    (error)))))))))))
                                                                    [f_headList_287
                                                                    v3_shape_tail_257_59]])
                                                                    [f_tailList_288
                                                                    v3_shape_tail_257_59]])
                                                                    [f_headList_287
                                                                    pv11_pair_b_260]])
                                                                    [f_tailList_288
                                                                    pv11_pair_b_260]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                            (error))))
                                      (error))))
                                (error)))))))))
                 (lam exn2n_132_291
                   (lam k_lane86join_k_172_292
                     (lam WS_DX_uw_25_293
                       (lam WS_X_uw_8_294
                         (lam WS_Y_uw_14_295
                           (lam exneg_131_296
                             (lam WS_NUM_297
                               (case
                                 [(builtin equalsInteger)
                                   exn2n_132_291
                                   (con integer 0)]
                                 [(lam exn_136_201
                                    [(lam tlt_140_203
                                       [(lam tq_145_207
                                          [k_lane86join_k_172_292
                                            WS_DX_uw_25_293
                                            [factor_300 tlt_140_203 tq_145_207]
                                            WS_X_uw_8_294
                                            WS_Y_uw_14_295])
                                         [(builtin quotientInteger)
                                           [factor_300 tlt_140_203 exn_136_201]
                                           exn2n_132_291]])
                                      [(builtin lessThanInteger)
                                        exn_136_201
                                        (con integer 0)]])
                                   [factor_300 exneg_131_296 WS_NUM_297]]
                                 [(lam r25dead_130_200
                                    [k_lane86join_k_172_292
                                      WS_DX_uw_25_293
                                      (con integer 0)
                                      WS_X_uw_8_294
                                      WS_Y_uw_14_295])
                                   [(builtin quotientInteger)
                                     (con integer 1)
                                     (con integer 0)]]))))))))])
              (lam ctx_299
                [f_chooseData_289
                  ctx_299
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (lam exneg_131_301
             (lam WS_DEN_302
               (case
                 exneg_131_301
                 WS_DEN_302
                 [(builtin subtractInteger) (con integer 0) WS_DEN_302])))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])