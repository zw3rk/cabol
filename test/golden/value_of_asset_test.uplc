(program 1.1.0
[(lam f_headList_337
   [(lam f_tailList_338
      [(lam f_nullList_339
         [(lam f_chooseData_340
            [(lam f_fstPair_341
               [(lam f_sndPair_342
                  [(lam factor_343
                     [(lam Z_303
                        (lam ctx_0
                          (case
                            [factor_343 ctx_0]
                            (error)
                            (case
                              [(builtin unConstrData) ctx_0]
                              (lam pv11_pair_a_317
                                (lam pv11_pair_b_318
                                  (case
                                    [(builtin equalsInteger)
                                      pv11_pair_a_317
                                      (con integer 0)]
                                    (error)
                                    (case
                                      pv11_pair_b_318
                                      (lam pv11_list_h_335
                                        (lam pv11_list_t_336
                                          (case
                                            pv11_list_t_336
                                            (lam pv11_list_h_333
                                              (lam pv11_list_t_334
                                                [(lam D_REDEEMER_12
                                                   (case
                                                     pv11_list_t_334
                                                     (lam pv11_list_h_331
                                                       (lam pv11_list_t_332
                                                         (case
                                                           pv11_list_t_332
                                                           (lam pv11_list_h_329
                                                             (lam pv11_list_t_330
                                                               (error)))
                                                           (case
                                                             [factor_343
                                                               pv11_list_h_335]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_335]
                                                               (lam pv11_pair_a_315
                                                                 (lam pv11_pair_b_316
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_315
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    [f_nullList_339
                                                                    [f_tailList_338
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_316]]]
                                                                    (error)
                                                                    (case
                                                                    [factor_343
                                                                    pv11_list_h_331]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_331]
                                                                    (lam pv11_pair_a_313
                                                                    (lam pv11_pair_b_314
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_313
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_314
                                                                    (lam pv11_list_h_327
                                                                    (lam pv11_list_t_328
                                                                    (case
                                                                    pv11_list_t_328
                                                                    (lam pv11_list_h_325
                                                                    (lam pv11_list_t_326
                                                                    (case
                                                                    pv11_list_t_326
                                                                    (lam pv11_list_h_323
                                                                    (lam pv11_list_t_324
                                                                    (error)))
                                                                    (case
                                                                    [factor_343
                                                                    pv11_list_h_327]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_327]
                                                                    (lam pv11_pair_a_311
                                                                    (lam pv11_pair_b_312
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_311
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_274_59
                                                                    [(lam v3_pay_txid_260_60
                                                                    [(lam v3_shape_tail_275_61
                                                                    [(lam v3_pay_idx_261_62
                                                                    (case
                                                                    v3_shape_tail_275_61
                                                                    (lam pv11_list_h_321
                                                                    (lam pv11_list_t_322
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_340
                                                                    v3_pay_txid_260_60
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_340
                                                                    v3_pay_idx_261_62
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_242_84
                                                                    [(lam voa_cached_outer_1_96
                                                                    [(lam WS_AMOUNT_A1_129
                                                                    [(lam WS_AMOUNT_A2_162
                                                                    [(lam WS_AMOUNT_B1_195
                                                                    [(lam WS_AMOUNT_XX_228
                                                                    [(lam WS_AMOUNT_AX_261
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_A1_129
                                                                    (con integer 100)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_A2_162
                                                                    (con integer 50)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_B1_195
                                                                    (con integer 7)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_XX_228
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_AX_261
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))))
                                                                    [Z_303
                                                                    (lam lookup_self_209_234
                                                                    (lam lookup_lst_210_235
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_210_235]
                                                                    [(lam lookup_head_p_212_237
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_212_237]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    [lookup_self_209_234
                                                                    [f_tailList_338
                                                                    lookup_lst_210_235]]
                                                                    [Z_303
                                                                    (lam lookup_self_194_247
                                                                    (lam lookup_lst_195_248
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_195_248]
                                                                    [(lam lookup_head_p_197_250
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_197_250]
                                                                    [(builtin bData)
                                                                    (con bytestring #5151)]]
                                                                    [lookup_self_194_247
                                                                    [f_tailList_338
                                                                    lookup_lst_195_248]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_197_250]]))
                                                                    [f_headList_337
                                                                    lookup_lst_195_248]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_212_237]]]))
                                                                    [f_headList_337
                                                                    lookup_lst_210_235]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_96]])
                                                                    [Z_303
                                                                    (lam lookup_self_170_201
                                                                    (lam lookup_lst_171_202
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_171_202]
                                                                    [(lam lookup_head_p_173_204
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_173_204]
                                                                    [(builtin bData)
                                                                    (con bytestring #5a5a)]]
                                                                    [lookup_self_170_201
                                                                    [f_tailList_338
                                                                    lookup_lst_171_202]]
                                                                    [Z_303
                                                                    (lam lookup_self_155_214
                                                                    (lam lookup_lst_156_215
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_156_215]
                                                                    [(lam lookup_head_p_158_217
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_158_217]
                                                                    [(builtin bData)
                                                                    (con bytestring #5151)]]
                                                                    [lookup_self_155_214
                                                                    [f_tailList_338
                                                                    lookup_lst_156_215]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_158_217]]))
                                                                    [f_headList_337
                                                                    lookup_lst_156_215]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_173_204]]]))
                                                                    [f_headList_337
                                                                    lookup_lst_171_202]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_96]])
                                                                    [Z_303
                                                                    (lam lookup_self_131_168
                                                                    (lam lookup_lst_132_169
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_132_169]
                                                                    [(lam lookup_head_p_134_171
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_134_171]
                                                                    [(builtin bData)
                                                                    (con bytestring #4242)]]
                                                                    [lookup_self_131_168
                                                                    [f_tailList_338
                                                                    lookup_lst_132_169]]
                                                                    [Z_303
                                                                    (lam lookup_self_116_181
                                                                    (lam lookup_lst_117_182
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_117_182]
                                                                    [(lam lookup_head_p_119_184
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_119_184]
                                                                    [(builtin bData)
                                                                    (con bytestring #4d31)]]
                                                                    [lookup_self_116_181
                                                                    [f_tailList_338
                                                                    lookup_lst_117_182]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_119_184]]))
                                                                    [f_headList_337
                                                                    lookup_lst_117_182]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_134_171]]]))
                                                                    [f_headList_337
                                                                    lookup_lst_132_169]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_96]])
                                                                    [Z_303
                                                                    (lam lookup_self_92_135
                                                                    (lam lookup_lst_93_136
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_93_136]
                                                                    [(lam lookup_head_p_95_138
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_95_138]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    [lookup_self_92_135
                                                                    [f_tailList_338
                                                                    lookup_lst_93_136]]
                                                                    [Z_303
                                                                    (lam lookup_self_77_148
                                                                    (lam lookup_lst_78_149
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_78_149]
                                                                    [(lam lookup_head_p_80_151
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_80_151]
                                                                    [(builtin bData)
                                                                    (con bytestring #4e32)]]
                                                                    [lookup_self_77_148
                                                                    [f_tailList_338
                                                                    lookup_lst_78_149]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_80_151]]))
                                                                    [f_headList_337
                                                                    lookup_lst_78_149]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_95_138]]]))
                                                                    [f_headList_337
                                                                    lookup_lst_93_136]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_96]])
                                                                    [Z_303
                                                                    (lam lookup_self_53_102
                                                                    (lam lookup_lst_54_103
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_54_103]
                                                                    [(lam lookup_head_p_56_105
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_56_105]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    [lookup_self_53_102
                                                                    [f_tailList_338
                                                                    lookup_lst_54_103]]
                                                                    [Z_303
                                                                    (lam lookup_self_38_115
                                                                    (lam lookup_lst_39_116
                                                                    (case
                                                                    [f_nullList_339
                                                                    lookup_lst_39_116]
                                                                    [(lam lookup_head_p_41_118
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_341
                                                                    lookup_head_p_41_118]
                                                                    [(builtin bData)
                                                                    (con bytestring #4e31)]]
                                                                    [lookup_self_38_115
                                                                    [f_tailList_338
                                                                    lookup_lst_39_116]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_41_118]]))
                                                                    [f_headList_337
                                                                    lookup_lst_39_116]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_342
                                                                    lookup_head_p_56_105]]]))
                                                                    [f_headList_337
                                                                    lookup_lst_54_103]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_96]])
                                                                    [(builtin unMapData)
                                                                    [f_headList_337
                                                                    [f_tailList_338
                                                                    [f_sndPair_342
                                                                    [(builtin unConstrData)
                                                                    [f_headList_337
                                                                    [(builtin unListData)
                                                                    [f_headList_337
                                                                    [f_tailList_338
                                                                    [f_tailList_338
                                                                    pv11_pair_b_316]]]]]]]]]]])
                                                                    (case
                                                                    [factor_343
                                                                    pv11_list_h_325]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_325]
                                                                    (lam pv11_pair_a_309
                                                                    (lam pv11_pair_b_310
                                                                    (case
                                                                    pv11_pair_b_310
                                                                    (lam pv11_list_h_319
                                                                    (lam pv11_list_t_320
                                                                    (case
                                                                    [f_nullList_339
                                                                    pv11_list_t_320]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_309
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_309
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [f_headList_337
                                                                    v3_shape_tail_274_59]])
                                                                    [f_tailList_338
                                                                    v3_shape_tail_274_59]])
                                                                    [f_headList_337
                                                                    pv11_pair_b_312]])
                                                                    [f_tailList_338
                                                                    pv11_pair_b_312]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                                     (error)))
                                                  [f_headList_337
                                                    pv11_list_t_336]]))
                                            (error))))
                                      (error)))))))))
                       (lam f_304
                         [(lam x_305 [f_304 (lam v_306 [x_305 x_305 v_306])])
                           (lam x_307 [f_304 (lam v_308 [x_307 x_307 v_308])])])])
                    (lam ctx_344
                      [f_chooseData_340
                        ctx_344
                        (con bool True)
                        (con bool False)
                        (con bool False)
                        (con bool False)
                        (con bool False)])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin chooseData))])
        (force (builtin nullList))])
     (force (builtin tailList))])
  (force (builtin headList))])